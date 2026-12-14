import 'package:provider/provider.dart';
import 'ne_nehir/providers/ne_auth_providers.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'package:flutter/material.dart';
import 'ab_alara/ab_theme.dart';
import 'ne_nehir/ne_main.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(
    ChangeNotifierProvider(
      create: (_) => AuthProvider(),
      child: const SmartPackApp(),
    ),
  );
}

class SmartPackApp extends StatelessWidget {
  const SmartPackApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'smartPack',
      theme: appTheme,
      home: const LoginScreen(),
    );
  }
}
