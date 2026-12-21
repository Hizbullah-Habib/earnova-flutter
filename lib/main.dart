import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/constants/app_constants.dart';
import 'core/theme/app_theme.dart';
import 'data/models/user_model.dart';
import 'features/admin/viewmodels/admin_viewmodel.dart';
import 'features/admin/views/admin_home_screen.dart';
import 'features/auth/viewmodels/auth_viewmodel.dart';
import 'features/auth/views/auth_screen.dart';
import 'features/client/viewmodels/client_viewmodel.dart';
import 'features/client/views/client_home_screen.dart';
import 'features/student/viewmodels/student_viewmodel.dart';
import 'features/student/views/student_home_screen.dart';
import 'firebase_options.dart';
import 'shared/enums/user_role.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    ).timeout(const Duration(seconds: 15));
  } catch (_) {}
  runApp(const EarnovaApp());
}

class EarnovaApp extends StatelessWidget {
  const EarnovaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthViewModel()),
        ChangeNotifierProvider(create: (_) => AdminViewModel()),
        ChangeNotifierProvider(create: (_) => ClientViewModel()),
        ChangeNotifierProvider(create: (_) => StudentViewModel()),
      ],
      child: MaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: const _SessionGate(),
      ),
    );
  }
}

class _SessionGate extends StatelessWidget {
  const _SessionGate();

  @override
  Widget build(BuildContext context) {
    final authVm = context.read<AuthViewModel>();
    if (!authVm.hasActiveFirebaseSession) {
      return const AuthScreen();
    }

    return FutureBuilder<AppUser?>(
      future: authVm.getCurrentAppUser(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(color: AppColors.primaryGreen),
            ),
          );
        }

        final user = snapshot.data;
        if (user == null) {
          return const AuthScreen();
        }

        if (user.accountStatus.toLowerCase() == 'suspended') {
          authVm.signOut();
          return const AuthScreen();
        }

        switch (UserRole.fromString(user.role)) {
          case UserRole.admin:
            return AdminHomeScreen(user: user);
          case UserRole.client:
            return ClientHomeScreen(user: user);
          case UserRole.student:
            return StudentHomeScreen(user: user);
        }
      },
    );
  }
}