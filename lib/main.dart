import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:developer' as developer;

import 'firebase_options.dart';

import 'providers/transaction_provider.dart';
import 'providers/theme_provider.dart';
import 'providers/category_provider.dart';
import 'providers/budget_provider.dart';
import 'utils/theme.dart' as app_theme;
import 'utils/notification_service.dart';
import 'screens/home_screen.dart';
import 'screens/add_expense_screen.dart';
import 'screens/summary_screen.dart';
import 'screens/category_screen.dart';
import 'screens/settings_screen.dart';
import 'services/firestore_service.dart';
import 'services/transaction_repository.dart';
import 'services/sms_expense_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize timezone DB for scheduled notifications and set local location
  tz.initializeTimeZones();
  try {
    // Try common local defaults if available; adjust as needed
    // You can change 'Asia/Kolkata' to your preferred region
    tz.setLocalLocation(tz.getLocation('Asia/Kolkata'));
  } catch (_) {}

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  final auth = FirebaseAuth.instance;
  String userId = 'offline_user'; // Default fallback
  
  try {
    if (auth.currentUser == null) {
      await auth.signInAnonymously();
    }
    userId = auth.currentUser!.uid;
  } catch (e) {
    developer.log('Firebase Auth not configured: $e', name: 'BudgetBuddy.Auth');
    // App will continue with offline_user ID
  }

  // Initialize notifications
  await NotificationService.instance.init();
  // Restore any saved notification schedules (daily/weekly/monthly)
  await NotificationService.instance.restoreSchedules();

  // Load theme preference before runApp
  final themeProvider = await ThemeProvider.init();
  final transactionRepository =
      FirestoreTransactionRepository(userId: userId);

  runApp(
    MultiProvider(
      providers: [
        Provider<TransactionRepository>.value(value: transactionRepository),
        ChangeNotifierProvider(
          create: (_) => TransactionProvider(repository: transactionRepository)
            ..bootstrap(),
        ),
        // Provide an already-initialized ThemeProvider using .value to avoid disposal issues
        ChangeNotifierProvider<ThemeProvider>.value(value: themeProvider),
        ChangeNotifierProvider(create: (_) => CategoryProvider()),
        ChangeNotifierProvider(create: (_) => BudgetProvider()..loadFor(DateTime.now())),
      ],
      child: const BudgetBuddyApp(),
    ),
  );

  // Start SMS auto-expense listener (Android only)
  // Delayed to ensure app is up and permissions can prompt correctly
  WidgetsBinding.instance.addPostFrameCallback((_) async {
    final smsService = SMSExpenseService(repository: transactionRepository);
    await smsService.start();
  });
}

class BudgetBuddyApp extends StatelessWidget {
  const BudgetBuddyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>();

    return MaterialApp(
      title: 'Budget Buddy',
      debugShowCheckedModeBanner: false,
      themeMode: theme.themeMode,
      theme: app_theme.lightTheme.copyWith(
        textTheme: GoogleFonts.poppinsTextTheme(),
      ),
      darkTheme: app_theme.darkTheme.copyWith(
        textTheme: GoogleFonts.poppinsTextTheme(ThemeData.dark().textTheme),
      ),
      initialRoute: HomeScreen.route,
      routes: {
        HomeScreen.route: (_) => const HomeScreen(),
        AddExpenseScreen.route: (_) => const AddExpenseScreen(),
        SummaryScreen.route: (_) => const SummaryScreen(),
        CategoryScreen.route: (_) => const CategoryScreen(),
        SettingsScreen.route: (_) => const SettingsScreen(),
      },
    );
  }
}
