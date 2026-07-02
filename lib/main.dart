import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'solver/dds_solver.dart';
import 'ui/screens/puzzle_list_screen.dart';
import 'ui/theme/app_theme.dart';

import 'dart:io';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'database/puzzle_importer.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (Platform.isWindows || Platform.isLinux) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  // Initialise the DDS engine (loads dds.dll if available).
  // Falls back to Dart alpha-beta if DLL is not found.
  DdsSolver.instance.init();

  // Import puzzles from JSON if database is empty
  await PuzzleImporter.importPuzzlesIfEmpty();

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );

  runApp(const TrickSolverApp());
}

class TrickSolverApp extends StatelessWidget {
  const TrickSolverApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Trick Solver — Double Dummy',
      theme: AppTheme.theme,
      debugShowCheckedModeBanner: false,
      home: const PuzzleListScreen(),
    );
  }
}
