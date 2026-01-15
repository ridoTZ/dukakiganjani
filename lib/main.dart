import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'onboarding.dart';
import 'auth/owner_login.dart';
import 'auth/employee_login.dart';
import 'auth/owner_register.dart';
import 'pages/store_list.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://qzeeggpkjqoqwqskxotq.supabase.co',
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InF6ZWVnZ3BranFvcXdxc2t4b3RxIiwicm9sZSI6ImFub24iLCJpYXQiOjE3Njc2MjA2MTIsImV4cCI6MjA4MzE5NjYxMn0.V55wn1GdjAMTaI1RqkEd6aW9KLlanEarU0S4kmXwirw',
  );

  await EasyLocalization.ensureInitialized();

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
      child: const MyApp(),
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
        '/employee_login': (context) => const EmployeeLoginPage(),
        '/store_list': (context) => const StoreListPage(),
      },
      home: const OnboardingPage(),
    );
  }
}
