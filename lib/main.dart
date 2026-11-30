import 'package:flutter/material.dart';

void main() {
  runApp(const PeopleBookApp());
}

class PeopleBookApp extends StatelessWidget {
  const PeopleBookApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'People Book',
      home: Scaffold(
        body: Center(child: Text('People Book')),
      ),
    );
  }
}
