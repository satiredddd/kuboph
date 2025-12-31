import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'Login_Module/login.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Hide the black system status bar permanently (won't reappear when tapped)
  SystemChrome.setEnabledSystemUIMode(
    SystemUiMode.immersiveSticky,
  );

  if (kIsWeb) {
    await Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: "AIzaSyBKbVKLxT_wUN-C9OkSteaPtvyYixFDWV4",
        authDomain: "kubo-ph.firebaseapp.com",
        projectId: "kubo-ph",
        storageBucket: "kubo-ph.firebasestorage.app",
        messagingSenderId: "955370405797",
        appId: "1:955370405797:web:f0bd167040848f2792724c",
      ),
    );
  } else {
    await Firebase.initializeApp();
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const LoginScreen(),
    );
  }
}