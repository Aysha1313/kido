import 'dart:io';

import 'package:double_dummy_solver/app.dart';
import 'package:double_dummy_solver/core/constants/app_constants.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final directory = await Directory.systemTemp.createTemp('double_dummy_integration');
    Hive.init(directory.path);
    await Hive.openBox<dynamic>(AppConstants.recentPuzzlesBoxName);
  });

  testWidgets('app boots to home screen', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: DoubleDummyApp()));
    await tester.pumpAndSettle();
    expect(find.text('Double Dummy Solver'), findsOneWidget);
  });
}