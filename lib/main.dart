import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

import 'Login_Module/login.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase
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

  // Request camera permission at startup (important for AR)
  if (!kIsWeb) {
    await Permission.camera.request();
  }

  // Set system UI mode AFTER permissions
  // Use manual mode instead of immersiveSticky to allow permission dialogs
  SystemChrome.setEnabledSystemUIMode(
    SystemUiMode.manual,
    overlays: [], // This hides both status bar and navigation bar
  );

  // Set dark status bar style
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blue,
        // Ensure proper rendering for WebView
        useMaterial3: true,
      ),
      home: const LoginScreen(),
    );
  }
}