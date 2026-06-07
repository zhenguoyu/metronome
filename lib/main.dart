import 'package:flutter/material.dart';

void main() {
  runApp(const MetronomeApp());
}

class MetronomeApp extends StatelessWidget {
  const MetronomeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: '古筝节拍器',
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(
          child: Text('古筝节拍器 MVP'),
        ),
      ),
    );
  }
}
