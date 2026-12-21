import 'package:flutter/material.dart';

import 'screens/splash_screen.dart';
import 'services/api_service.dart';
import 'services/session_service.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AgrawalSamajApp());
}

class AgrawalSamajApp extends StatelessWidget {
  final ApiService? apiService;
  final SessionService? sessionService;
  final Duration splashDuration;

  const AgrawalSamajApp({
    super.key,
    this.apiService,
    this.sessionService,
    this.splashDuration = const Duration(milliseconds: 1600),
  });

  @override
  Widget build(BuildContext context) {
    final resolvedApi = apiService ?? ApiService();
    final resolvedSession = sessionService ?? SessionService();

    return MaterialApp(
      title: 'Agrawal Samaj Karnataka',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: SplashScreen(
        apiService: resolvedApi,
        sessionService: resolvedSession,
        splashDuration: splashDuration,
      ),
    );
  }
}
