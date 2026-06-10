import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/constants/app_constants.dart';
import 'router.dart';

class DoubleDummyApp extends ConsumerWidget {
  const DoubleDummyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1F4B4A),
          primary: const Color(0xFF1F4B4A),
          secondary: const Color(0xFFC47F2C),
          surface: const Color(0xFFF7F3EA),
        ),
        scaffoldBackgroundColor: const Color(0xFFF3EEE3),
        useMaterial3: true,
      ),
      routerConfig: router,
    );
  }
}