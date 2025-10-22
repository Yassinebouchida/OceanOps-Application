import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_options.dart';

import 'theme.dart';        // ✅ custom theme
import 'src/auth_gate.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Enable local cache (explicit, even though it’s default)
  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: true,
    cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
  );

  runApp(const OceanOpsApp());
}

class OceanOpsApp extends StatelessWidget {
  const OceanOpsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'OceanOps',
      debugShowCheckedModeBanner: false,
      theme: OceanOpsTheme.theme,   // ✅ use your centralized theme
      home: const AuthGate(),
    );
  }
}
