import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

/// Staff app — M6. Scaffold inicial: login placeholder mientras se
/// construye el dominio compartido y los adaptadores.
void main() => runApp(const StaffApp());

class StaffApp extends StatelessWidget {
  const StaffApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Vira Vira Staff',
        debugShowCheckedModeBanner: false,
        theme: VvTheme.light(),
        home: const Scaffold(
          body: SafeArea(
            child: Center(child: Text('Vira Vira — Equipo')),
          ),
        ),
      );
}
