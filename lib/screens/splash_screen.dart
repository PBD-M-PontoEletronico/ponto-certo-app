import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../services/auth_service.dart';
import '../services/sync_service.dart';
import 'login_screen.dart';
import 'porta_de_entrada.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  final AuthService _authService = AuthService();
  final SyncService _syncService = SyncService();

  @override
  void initState() {
    super.initState();
    _decidirRota();
  }

  Future<void> _decidirRota() async {
    final temSessao = await _authService.hasSession();

    if (temSessao) {
      // Já logado antes: tenta sincronizar (se tiver internet), mas
      // segue para a Home de qualquer forma, mesmo offline ou se
      // a sincronização falhar — usando os dados já salvos localmente.
      await _syncService.sincronizar();
    } else {
      // Delay só pra dar tempo da splash aparecer antes do login
      await Future.delayed(const Duration(milliseconds: 600));
    }

    if (!mounted) return;

    if (temSessao) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const PortaDeEntrada()),
      );
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'PontoCerto',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: AppTheme.texto,
              ),
            ),
            SizedBox(height: 28),
            SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
          ],
        ),
      ),
    );
  }
}
