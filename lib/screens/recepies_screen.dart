import 'package:flutter/material.dart';

class RecepiesScreen extends StatelessWidget {
  const RecepiesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Список рецептов'),
      ),
      body: const Center(
        child: Text('Пока рецептов нет'),
      ),
    );
  }
}

