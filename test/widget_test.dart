import 'package:ct_app/main.dart';
import 'package:ct_app/ui/case_controller.dart';
import 'package:ct_app/ui/widgets/input_cards.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('HomeScreen renders without overflow at 1.5x text scale on 360x640', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controller = CaseController();
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
        child: CtAssistantApp(controller: controller),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('LR-5'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Selecting LR-TIV locks major feature chips and shows explanation', (
    tester,
  ) async {
    final controller = CaseController();
    await tester.pumpWidget(CtAssistantApp(controller: controller));
    await tester.pumpAndSettle();

    final tivChip = find.text('Tumor in Vein (LR-TIV)');
    await tester.ensureVisible(tivChip);
    await tester.tap(tivChip);
    await tester.pumpAndSettle();

    expect(controller.isTableLocked, isTrue);
    expect(find.text('LR-TIV'), findsOneWidget);
    expect(
      find.textContaining('LR-TIV override active'),
      findsWidgets,
    );
  });

  testWidgets('Segment chips meet 48x48 dp minimum tap target', (tester) async {
    final controller = CaseController();
    await tester.pumpWidget(CtAssistantApp(controller: controller));
    await tester.pumpAndSettle();

    final chipFinder = find.widgetWithText(TapTargetChip, 'VI');
    final size = tester.getSize(chipFinder);
    expect(size.width, greaterThanOrEqualTo(48.0));
    expect(size.height, greaterThanOrEqualTo(48.0));
  });

  testWidgets('Reset case with Undo restores previous segment', (tester) async {
    final controller = CaseController();
    await tester.pumpWidget(CtAssistantApp(controller: controller));
    await tester.pumpAndSettle();

    final segII = find.widgetWithText(TapTargetChip, 'II');
    await tester.ensureVisible(segII);
    await tester.tap(segII);
    await tester.pumpAndSettle();
    expect(controller.input.couinaudSegment, 'II');

    await tester.tap(find.byTooltip('Reset Case'));
    await tester.pumpAndSettle();
    expect(controller.input.couinaudSegment, 'VI');

    await tester.tap(find.text('UNDO'));
    await tester.pumpAndSettle();
    expect(controller.input.couinaudSegment, 'II');
  });
}
