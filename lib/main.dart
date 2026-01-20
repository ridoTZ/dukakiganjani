import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthState, AuthUser;
import 'package:provider/provider.dart';
import 'onboarding.dart';
import 'auth/owner_login.dart';
import 'auth/employee_login.dart';
import 'auth/owner_register.dart';
import 'pages/store_list.dart';
import 'pages/dashboard.dart';
import 'services/auth_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://qzeeggpkjqoqwqskxotq.supabase.co',
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InF6ZWVnZ3BranFvcXdxc2t4b3RxIiwicm9sZSI6ImFub24iLCJpYXQiOjE3Njc2MjA2MTIsImV4cCI6MjA4MzE5NjYxMn0.V55wn1GdjAMTaI1RqkEd6aW9KLlanEarU0S4kmXwirw',
  );

  await EasyLocalization.ensureInitialized();

  // Initialize AuthService
  final authService = AuthService();
  await authService.initialize();

  // Ensure status bar is visible with proper styling for green theme
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
  ));

  // Keep status bar visible
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.manual, overlays: [SystemUiOverlay.top]);

  runApp(
    EasyLocalization(
      supportedLocales: [const Locale('en'), const Locale('sw')],
      path: 'assets/translations',
      startLocale: const Locale('sw'),
      fallbackLocale: const Locale('sw'),
      child: ChangeNotifierProvider.value(
        value: authService,
        child: const MyApp(),
      ),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Duka Ganjani',
      localizationsDelegates: context.localizationDelegates,
      supportedLocales: context.supportedLocales,
      routes: {
        '/owner_login': (context) => const OwnerLoginPage(),
        '/owner_register': (context) => const OwnerRegisterPage(),
        '/employee_login': (context) =>  EmployeeLoginPage(),
        '/store_list': (context) => const StoreListPage(),
      },
      home: const AuthWrapper(),
    );
  }
}

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthService>(
      builder: (context, authService, child) {
        switch (authService.authState) {
          case AuthState.initial:
            return const Scaffold(
              body: Center(
                child: CircularProgressIndicator(),
              ),
            );
          case AuthState.authenticated:
            return _buildAuthenticatedScreen(authService.currentUser!);
          case AuthState.offlineAuthenticated:
            return _buildOfflineAuthenticatedScreen(authService);
          case AuthState.unauthenticated:
          case AuthState.error:
          default:
            return OnboardingPage();
        }
      },
    );
  }

  Widget _buildAuthenticatedScreen(AuthUser user) {
    if (user.isOwner) {
      // Owner - go to store list if multiple stores, or dashboard if single store
      if (user.stores == null || user.stores!.isEmpty) {
        return const StoreListPage();
      } else if (user.stores!.length == 1) {
        return OwnerDashboardPage(store: user.stores!.first);
      } else {
        return const StoreListPage();
      }
    } else {
      // Employee - go to employee dashboard
      if (user.store != null) {
        return EmployeeDashboardPage(store: user.store!, employee: user.employee!);
      } else {
        // No store assigned, go back to login
        return EmployeeLoginPage();
      }
    }
  }

  Widget _buildOfflineAuthenticatedScreen(AuthService authService) {
    final user = authService.currentUser!;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.wifi_off,
                size: 80,
                color: Colors.grey.shade400,
              ),
              const SizedBox(height: 24),
              Text(
                'You are currently offline',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade800,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                authService.getOfflineMessage(),
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey.shade600,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: () => authService.logout(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                ),
                child: const Text('Logout'),
              ),
              const SizedBox(height: 16),
              TextButton(
                onPressed: () {
                  // Try to verify connection
                  authService.initialize();
                },
                child: const Text('Try Again'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
