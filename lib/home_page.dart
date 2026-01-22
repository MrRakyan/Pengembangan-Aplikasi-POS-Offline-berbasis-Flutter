import 'package:flutter/material.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Home Kasir')),
      body: const Center(
        child: Text(
          'Selamat datang di kasir offline!',
          style: TextStyle(fontSize: 18),
        ),
      ),
    );
  }
}
