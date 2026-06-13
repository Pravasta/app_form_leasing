import 'package:flutter/material.dart';

import 'inspection_form_screen.dart';

void main() {
  runApp(const AppLeasing());
}

class AppLeasing extends StatelessWidget {
  const AppLeasing({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Inspeksi Kendaraan',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue.shade800),
        useMaterial3: true,
      ),
      home: const InspectionFormScreen(),
    );
  }
}
