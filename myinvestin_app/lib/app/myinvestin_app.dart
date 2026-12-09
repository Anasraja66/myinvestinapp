import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../features/auth/presentation/splash_screen.dart';
import 'app_state.dart';

class MyInvestInApp extends StatelessWidget {
  final AppState appState;

  const MyInvestInApp({super.key, required this.appState});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MyInvestIn',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: SplashScreen(appState: appState),
    );
  }
}
