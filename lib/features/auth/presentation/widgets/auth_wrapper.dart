import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:latihan_009_aplikasi_mobile/features/auth/presentation/pages/login_screen.dart';
import 'package:latihan_009_aplikasi_mobile/features/dashboard/presentation/pages/dashboard_screen.dart';

/// Memantau perubahan status autentikasi Firebase dan mengarahkan halaman.
class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasData) {
          return DashboardScreen(
            key: ValueKey(snapshot.data!.uid),
            user: snapshot.data!,
          );
        }
        return const LoginScreen();
      },
    );
  }
}
