import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme.dart';
import 'firebase_options.dart';
import 'providers/providers.dart';
import 'screens/auth/login_screen.dart';
import 'screens/home/home_screen.dart';
import 'services/notification_service.dart';
import 'services/presence_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options:
    DefaultFirebaseOptions.currentPlatform,
  );

  // ------------------------------------------------------------
  // FIRESTORE OFFLINE CACHE
  // ------------------------------------------------------------

  FirebaseFirestore.instance.settings =
  const Settings(
    persistenceEnabled: true,
    cacheSizeBytes:
    Settings.CACHE_SIZE_UNLIMITED,
  );

  // ------------------------------------------------------------
  // FCM BACKGROUND HANDLER
  // ------------------------------------------------------------

  FirebaseMessaging.onBackgroundMessage(
    firebaseMessagingBackgroundHandler,
  );

  runApp(
    const ProviderScope(
      child: ChatApp(),
    ),
  );
}

class ChatApp extends StatelessWidget {
  const ChatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ChatApp',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: const AuthGate(),
    );
  }
}

// ============================================================
// AUTH GATE
// ============================================================

class AuthGate extends ConsumerStatefulWidget {
  const AuthGate({super.key});

  @override
  ConsumerState<AuthGate> createState() =>
      _AuthGateState();
}

class _AuthGateState
    extends ConsumerState<AuthGate> {
  String? _initializedUid;

  PresenceService? _presenceService;

  @override
  void dispose() {
    _presenceService?.dispose();
    super.dispose();
  }

  Future<void> _initializeUser(String uid) async {
    if (_initializedUid == uid) return;

    _initializedUid = uid;

    // ----------------------------------------------------------
    // PRESENCE
    // ----------------------------------------------------------

    _presenceService =
        PresenceService(uid);

    await _presenceService!.initialize();

    // ----------------------------------------------------------
    // NOTIFICATIONS
    // ----------------------------------------------------------

    await ref
        .read(notificationServiceProvider)
        .initialize(uid);
  }

  Future<void> _cleanupUser() async {
    await _presenceService?.setOffline();
    await _presenceService?.dispose();

    _presenceService = null;
    _initializedUid = null;
  }

  @override
  Widget build(
      BuildContext context,
      ) {
    final authState =
    ref.watch(authStateProvider);

    return authState.when(
      loading: () => const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      ),

      error: (error, _) => Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Something went wrong:\n$error',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),

      data: (user) {
        if (user == null) {
          if (_initializedUid != null) {
            Future.microtask(_cleanupUser);
          }

          return const LoginScreen();
        }

        Future.microtask(
              () => _initializeUser(user.uid),
        );

        return const HomeScreen();
      },
    );
  }
}