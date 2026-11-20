import 'package:flutter/material.dart';

class ShoppingScreen extends StatelessWidget {
  const ShoppingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
    padding: const EdgeInsets.all(16),
    children: const [
      Text(
        'Список покупок',
        style: TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.bold,
        ),
      ),

      SizedBox(height: 8),

      Text('Общие покупки'),

      SizedBox(height: 20),

      Card(
        child: ListTile(
          leading: Icon(Icons.circle_outlined),
          title: Text('Молоко'),
          trailing: Text('2 шт.'),
        ),
      ),

      Card(
        child: ListTile(
          leading: Icon(Icons.circle_outlined),
          title: Text('Корм для лошадей'),
          trailing: Text('1 шт.'),
        ),
      ),

      Card(
        child: ListTile(
          leading: Icon(Icons.circle_outlined),
          title: Text('Кофе'),
          trailing: Text('1 шт.'),
        ),
      ),
    ],
  );
}

}