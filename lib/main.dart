import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'notifiers/auth_notifier.dart';
import 'routes/app_router.dart';
import 'themes/app_theme.dart';

import 'services/api_client.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final token = prefs.getString('access_token');
  final hasToken = token != null && token.isNotEmpty;
  AuthNotifier.initialAuthState = hasToken;
  ApiClient().initialize(token: hasToken ? token : null);
  runApp(const ProviderScope(child: ManjuAdminApp()));
}

class ManjuAdminApp extends ConsumerWidget {
  const ManjuAdminApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: 'Manju Medical Admin Panel',
      theme: AppTheme.themeData,
      routerConfig: router,
      debugShowCheckedModeBanner: false,
    );
  }
}
