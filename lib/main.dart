import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:media_dashboard/firebase_options.dart';

import 'common/app_theme.dart';
import 'core/di/injection.dart';
import 'core/observability/telemetry.dart';
import 'features/admin/presentation/pages/admin_page.dart';
import 'features/auth/presentation/cubit/auth_cubit.dart';
import 'features/auth/presentation/cubit/auth_state.dart';
import 'features/auth/presentation/pages/login_page.dart';
import 'features/dashboard/presentation/pages/dashboard_page.dart';

/// Web has no `google-services.json` equivalent, so its options must be passed
/// explicitly. Android and iOS read theirs from the bundled config files.
const _webFirebaseOptions = FirebaseOptions(
  apiKey: "AIzaSyC82jc5_otIeVTOBCWjVmoS0EgA4EcFhCA",
  authDomain: "media-dashboard-c0298.firebaseapp.com",
  projectId: "media-dashboard-c0298",
  storageBucket: "media-dashboard-c0298.firebasestorage.app",
  messagingSenderId: "249974149109",
  appId: "1:249974149109:web:5b41fc28dea42827981abc",
  measurementId: "G-XTR2ZY6C4Z",
);

void main() async {
  // Ensure Flutter engine is initialized
  WidgetsFlutterBinding.ensureInitialized();

  // Firebase comes up before the repositories are built, so the availability
  // check they perform sees the real result. Without a usable config the app
  // keeps running purely off the Hive cache.
  try {
    await Firebase.initializeApp(
      options: kIsWeb
          ? _webFirebaseOptions
          : DefaultFirebaseOptions.currentPlatform,
    );
    debugPrint('Firebase initialized successfully.');
  } catch (e) {
    debugPrint('Firebase unavailable: $e. Running from local Hive storage.');
  }

  // Analytics + Crashlytics. Installs the global error handlers, and no-ops
  // entirely when Firebase is unavailable (or on web, where Crashlytics has no
  // implementation).
  await telemetry.init();

  // Initialize service locator (also opens the Hive boxes)
  await initDependencies();

  // Force Landscape Orientation for TVs, Tablets and mobile landscape constraints
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext buildContext) {
    return BlocProvider<AuthCubit>(
      create: (context) => sl<AuthCubit>()..checkCurrentUser(),
      child: MaterialApp(
        title: 'Media Dashboard',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        // AuthGate owns routing — there are deliberately no named routes that
        // could reach the dashboard or console without a session.
        home: const AuthGate(),
      ),
    );
  }
}

/// Single source of truth for what the app shows: the persisted Hive session
/// decides between the login form, the admin console and the viewer dashboard.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext buildContext) {
    return BlocBuilder<AuthCubit, AuthState>(
      builder: (context, state) {
        if (state is AuthAuthenticated) {
          return state.user.isAdmin ? const AdminPage() : const DashboardPage();
        }
        return const LoginPage();
      },
    );
  }
}
