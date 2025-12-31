import 'package:flutter/material.dart';

class ARPage extends StatefulWidget {
  const ARPage({Key? key}) : super(key: key);

  @override
  State<ARPage> createState() => _ARPageState();
}

class _ARPageState extends State<ARPage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AR Page'),
      ),
      body: const Center(
        child: Text(
          'AR view will go here',
          style: TextStyle(fontSize: 18),
        ),
      ),
    );
  }
}