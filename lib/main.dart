import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'screens/login_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/welcome_screen.dart';
import 'services/alarm_service.dart';
import 'design_system/app_colors.dart';
import 'firebase_options.dart';

@pragma('vm:entry-point')
Future<void> _backgroundHandler(RemoteMessage message) async {}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Firebase init
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform);
    }
  } catch (_) {}

  // Alarm / local-notification init
  await AlarmService.init();

  // FCM background handler
  FirebaseMessaging.onBackgroundMessage(_backgroundHandler);

  // Print FCM token for ESP32 config
  FirebaseMessaging.instance.getToken().then((token) {
    // ignore: avoid_print
    print('==== TOKEN FCM ====\n${token ?? 'null'}\n===================');
  });

  runApp(const MyApp());
}

// ──────────────────────────────────────────────────────────────
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'IoT Monitor',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.dark(primary: AppColors.primary),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFF080C14),
      ),
      // AuthWrapper is the single root that manages all auth transitions
      home: const AuthWrapper(),
    );
  }
}

// ──────────────────────────────────────────────────────────────
/// Listens to Firebase auth state and swaps between
/// LoginScreen → WelcomeScreen → DashboardScreen without any
/// manual Navigator.push calls, which caused the previous
/// navigation-stack bugs.
class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  User? _user;
  bool _showWelcome = false;

  // Track whether the very first auth-state event has been consumed.
  // On cold start, Firebase fires once with the already-logged-in user
  // (or null). We do NOT show the welcome screen for that event — only
  // for subsequent sign-in actions while the app is running.
  bool _isFirstEvent = true;

  @override
  void initState() {
    super.initState();
    // Seed with the synchronously-known current user so there is no
    // flicker to LoginScreen on cold start when the user is already in.
    _user = FirebaseAuth.instance.currentUser;

    FirebaseAuth.instance.authStateChanges().listen((user) {
      if (!mounted) return;

      if (_isFirstEvent) {
        // Cold-start: just sync state, never show welcome screen.
        _isFirstEvent = false;
        setState(() => _user = user);
        return;
      }

      // Fresh login detected (null → user)
      if (user != null && _user == null) {
        setState(() {
          _user = user;
          _showWelcome = true;
        });
        return;
      }

      // Logout detected (user → null)
      setState(() {
        _user = user;
        _showWelcome = false;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    // ── Not logged in ──
    if (_user == null) {
      return const LoginScreen();
    }

    // ── Fresh login: show welcome animation ──
    if (_showWelcome) {
      final name = _user!.displayName?.isNotEmpty == true
          ? _user!.displayName!
          : _user!.email?.split('@').first ?? 'Utilizador';

      return WelcomeScreen(
        userName: name,
        onComplete: () {
          if (mounted) setState(() => _showWelcome = false);
        },
      );
    }

    // ── Logged in: main dashboard ──
    return const DashboardScreen();
  }
}
