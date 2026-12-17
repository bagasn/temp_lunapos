import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:pos/app.dart';
import 'package:pos/core/di/injection_container.dart';
import 'package:pos/core/firebase/firebase_options_dev.dart';
import 'package:pos/default_configuration.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: 'envs/prod.env');

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } on UnsupportedError catch (e) {
    debugPrint('[Firebase] Skipping initialization on this platform: $e');
  }

  await configureDependencies(Env.prod);
  await checkAndSetDeviceLocale();

  runApp(const Application());
}
