import 'package:flutter/material.dart';
import 'app/app_state.dart';
import 'app/myinvestin_app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final appState = AppState()..init();
  runApp(MyInvestInApp(appState: appState));
}
