import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'services/api_service.dart';
import 'services/notification_service.dart';
import 'services/pdf_export_service.dart';
import 'services/push_notification_service.dart';
import 'services/storage_service.dart';
import 'viewmodels/alert_incident_viewmodel.dart';
import 'viewmodels/analytics_viewmodel.dart';
import 'viewmodels/auth_viewmodel.dart';
import 'viewmodels/dashboard_viewmodel.dart';
import 'viewmodels/log_viewmodel.dart';
import 'viewmodels/network_tools_viewmodel.dart';
import 'viewmodels/network_viewmodel.dart';
import 'viewmodels/proxmox_viewmodel.dart';
import 'viewmodels/theme_viewmodel.dart';
import 'views/login_view.dart';
import 'views/splash_view.dart';
import 'views/main_shell_view.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  await NotificationService().initialize();
  await PushNotificationService().startListening();
  runApp(const ProxViewApp());
}

class ProxViewApp extends StatefulWidget {
  const ProxViewApp({super.key});

  @override
  State<ProxViewApp> createState() => _ProxViewAppState();
}

class _ProxViewAppState extends State<ProxViewApp> {
  late final StorageService _storageService;
  late final ApiService _apiService;
  late final PdfExportService _pdfExportService;
  late final NotificationService _notificationService;

  @override
  void initState() {
    super.initState();
    _storageService = StorageService();
    _apiService = ApiService(_storageService);
    _pdfExportService = PdfExportService(_apiService);
    _notificationService = NotificationService();
  }

  @override
  void dispose() {
    _apiService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<StorageService>.value(value: _storageService),
        Provider<ApiService>.value(value: _apiService),
        Provider<PdfExportService>.value(value: _pdfExportService),
        ChangeNotifierProvider<ThemeViewModel>(
          create: (_) => ThemeViewModel(_storageService)..loadTheme(),
        ),
        ChangeNotifierProvider<AuthViewModel>(
          create: (_) =>
              AuthViewModel(_apiService, _storageService)..initializeSession(),
        ),
        ChangeNotifierProvider<DashboardViewModel>(
          create: (_) => DashboardViewModel(_apiService),
        ),
        ChangeNotifierProvider<AlertIncidentViewModel>(
          create: (_) =>
              AlertIncidentViewModel(_apiService, _notificationService),
        ),
        ChangeNotifierProvider<AnalyticsViewModel>(
          create: (_) => AnalyticsViewModel(_apiService),
        ),
        ChangeNotifierProvider<NetworkViewModel>(
          create: (_) => NetworkViewModel(_apiService),
        ),
        ChangeNotifierProvider<NetworkToolsViewModel>(
          create: (_) => NetworkToolsViewModel(_apiService),
        ),
        ChangeNotifierProvider<ProxmoxViewModel>(
          create: (_) => ProxmoxViewModel(_apiService),
        ),
        ChangeNotifierProvider<LogViewModel>(
          create: (_) => LogViewModel(_apiService),
        ),
      ],
      child: Selector<ThemeViewModel, ThemeMode>(
        selector: (_, themeVm) => themeVm.themeMode,
        builder: (context, themeMode, _) {
          return MaterialApp(
            title: 'ProxView',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: themeMode,
            home: const _AuthGate(),
          );
        },
      ),
    );
  }
}

class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) {
    final status = context.select<AuthViewModel, AuthStatus>((vm) => vm.status);
    switch (status) {
      case AuthStatus.checking:
        return const SplashView();
      case AuthStatus.unauthenticated:
        return const LoginView();
      case AuthStatus.authenticated:
        return const MainShellView();
    }
  }
}