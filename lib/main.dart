import 'package:ct_app/data/case_repository.dart';
import 'package:ct_app/ui/case_controller.dart';
import 'package:ct_app/ui/home_screen.dart';
import 'package:flutter/material.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final repo = await CaseRepository.open();
  final controller = CaseController(repository: repo);
  await controller.loadDraftIfAvailable();
  runApp(CtAssistantApp(controller: controller));
}

class CtAssistantApp extends StatelessWidget {
  const CtAssistantApp({super.key, required this.controller});

  final CaseController controller;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CT Assistant',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: Colors.teal,
        useMaterial3: true,
        brightness: Brightness.light,
      ),
      darkTheme: ThemeData(
        colorSchemeSeed: Colors.teal,
        useMaterial3: true,
        brightness: Brightness.dark,
      ),
      themeMode: ThemeMode.system,
      home: HomeScreen(controller: controller),
    );
  }
}
