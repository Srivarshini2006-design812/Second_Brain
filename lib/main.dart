import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'firebase_options.dart';

import 'screens/auth/login_screen.dart';
import 'screens/root/bottom_nav_screen.dart';
import 'screens/lock/app_lock_screen.dart';

import 'theme/app_theme.dart';

import 'services/storage_service.dart';
import 'services/notification_service.dart';
import 'services/firebase_service.dart' as fb;

import 'providers/app_providers.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await StorageService.init();
  await NotificationService.init();

  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
  } catch (e) {
    debugPrint('FIREBASE ERROR: $e');
  }

  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeProvider);
    final settings = ref.watch(settingsProvider);
    final pin = settings['pin'] as String?;
    final pinEnabled = pin != null && pin.isNotEmpty;

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Second Brain',
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      home: pinEnabled ? AppLockScreen(correctPin: pin) : const _AuthGate(),
    );
  }
}

class _AuthGate extends ConsumerWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (Firebase.apps.isEmpty) return const LoginScreen();

    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        final user = snapshot.data;
        if (user != null) {
          // Sync profile from Firebase Auth + Firestore in background
          _syncProfile(ref, user);
          // BottomNavScreen uses real-time Firestore streams — data loads automatically
          return const BottomNavScreen();
        }
        return const LoginScreen();
      },
    );
  }

  void _syncProfile(WidgetRef ref, User user) {
    Future.microtask(() async {
      try {
        final name = user.displayName ?? '';
        final email = user.email ?? '';
        if (name.isNotEmpty || email.isNotEmpty) {
          ref.read(settingsProvider.notifier).setProfile({'name': name, 'email': email});
        }
        final profile = await fb.FirebaseService.fetchProfile();
        if (profile['name']!.isNotEmpty) {
          // Check ref is still valid before writing
          ref.read(settingsProvider.notifier).setProfile(profile);
        }
      } catch (e) {
        debugPrint('Profile sync error: $e');
      }
    });
  }
}
