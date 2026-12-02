import 'package:flutter/material.dart';

import 'activation.dart';
import 'screens/activation_screen.dart';
import 'screens/home_screen.dart';

void main() {
  runApp(const TmApp());
}

class TmApp extends StatelessWidget {
  const TmApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TM',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: Colors.blue,
        useMaterial3: true,
      ),
      home: const GateScreen(),
    );
  }
}

/// Gerbang awal: perangkat yang sudah aktif dan masih dalam masa tenggang
/// masuk ke Beranda; selain itu ke layar Aktivasi.
class GateScreen extends StatefulWidget {
  const GateScreen({super.key});

  @override
  State<GateScreen> createState() => _GateScreenState();
}

class _GateScreenState extends State<GateScreen> {
  final _activation = ActivationService();
  bool? _hasAccess;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    final ok = await _activation.hasAccess();
    if (mounted) setState(() => _hasAccess = ok);
  }

  @override
  Widget build(BuildContext context) {
    final ok = _hasAccess;
    if (ok == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (ok) {
      return HomeScreen(onLocked: _check);
    }
    return ActivationScreen(onActivated: _check);
  }
}
