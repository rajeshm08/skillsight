// ignore_for_file: deprecated_member_use

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'auth_gate.dart';
import 'firebase_options.dart';
import 'screens/public_proof_page.dart';
import 'screens/public_skill_passport_page.dart';
import 'theme/app_theme.dart';

const String appCheckToken = String.fromEnvironment('APPCHECK_TOKEN');
const String recaptchaSiteKey = '6LcCRlIuAAAAANRo3Uy7phwolwxoC0C7tQqievrt';
const bool useFirebaseEmulators = bool.fromEnvironment(
  'SKILLSIGHT_USE_FIREBASE_EMULATORS',
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  if (useFirebaseEmulators) {
    FirebaseAuth.instance.useAuthEmulator('127.0.0.1', 9099);
    FirebaseFirestore.instance.useFirestoreEmulator('127.0.0.1', 8080);
  }

  await FirebaseAppCheck.instance.activate(
    providerWeb: kDebugMode
        ? WebDebugProvider(
            debugToken: appCheckToken.isEmpty ? null : appCheckToken,
          )
        : ReCaptchaEnterpriseProvider(recaptchaSiteKey),
  );

  runApp(const SkillSightApp());
}

class SkillSightApp extends StatelessWidget {
  const SkillSightApp({super.key});

  @override
  Widget build(BuildContext context) {
    final passportId = Uri.base.queryParameters['passport'];
    final proofId = Uri.base.queryParameters['proof'];
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'SkillSight AI',
      theme: AppTheme.theme,
      home: passportId != null
          ? PublicSkillPassportPage(passportId: passportId)
          : proofId == null
          ? const AuthGate()
          : PublicProofPage(proofId: proofId),
    );
  }
}
