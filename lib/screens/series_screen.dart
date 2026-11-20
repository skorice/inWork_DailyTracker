import 'package:flutter/material.dart';

class SeriesScreen extends StatelessWidget {
  const SeriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Список сериалов'),
      ),
      body: const Center(
        child: Text('Пока сериалов нет'),
      ),
    );
  }
}

