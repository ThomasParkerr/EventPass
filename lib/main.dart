import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:provider/provider.dart';

// Firebase Imports
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'firebase_options.dart';

// Project Imports
import 'screens/auth_screens.dart';
import 'screens/home_screen.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';

// ─────────────────────────────────────────────────────────────────────────────
//  Background FCM handler (must be top-level)
// ─────────────────────────────────────────────────────────────────────────────
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  debugPrint('FCM background: ${message.messageId}');
}

// ─────────────────────────────────────────────────────────────────────────────
//  Entry point
// ─────────────────────────────────────────────────────────────────────────────
void main() async {
  // 1. Ensure Flutter is ready
  WidgetsFlutterBinding.ensureInitialized();

  // 2. Initialize Firebase with the options file you just generated
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // 3. Load environment variables (Paystack, Hubtel, etc.)
  // Make sure your .env file exists in the root and is in pubspec.yaml assets
  try {
    await dotenv.load(fileName: ".env");
  } catch (e) {
    debugPrint("Warning: Could not load .env file: $e");
  }

  // 4. Set up Background Messaging
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  // 5. Lock orientation to portrait (Optional but common for mobile apps)
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  runApp(
    ChangeNotifierProvider(
      create: (context) => AppState(),
      child: const EventPassEventsApp(),
    ),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
//  Root widget
// ─────────────────────────────────────────────────────────────────────────────
class EventPassEventsApp extends StatelessWidget {
  const EventPassEventsApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Using select or watch to listen for auth state changes
    final isLoggedIn = context.select((AppState state) => state.isLoggedIn);

    return MaterialApp(
      title: 'EventPass Events',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,

      // Decide start screen based on auth state
      home: isLoggedIn ? const HomeScreen() : const LoginScreen(),

      routes: {
        '/home': (_) => const HomeScreen(),
        '/login': (_) => const LoginScreen(),
        '/register': (_) => const RegisterScreen(),
      },

      // Custom builder for text scaling and responsiveness
      builder: (context, child) {
        final data = MediaQuery.of(context);
        return MediaQuery(
          data: data.copyWith(
            textScaler: TextScaler.linear(
              data.textScaler.scale(1.0).clamp(0.85, 1.2),
            ),
          ),
          child: child!,
        );
      },
    );
  }
}
