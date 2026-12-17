// Ponto de entrada do Discente+.
// Inicializa o Firebase (mensagens em primeiro/segundo plano), verifica se o
// onboarding inicial já foi concluído e inicia o aplicativo com o tema padrão.
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'firebase_options.dart';
import 'home_page.dart';
import 'pages/onboarding_page.dart';
import 'theme/app_theme.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  try {
    await FirebaseMessaging.instance.subscribeToTopic('avisos_gerais');
  } catch (e) {
    debugPrint('Aviso: Não foi possível inscrever no tópico agora (sem internet?): $e');
  }

  final prefs = await SharedPreferences.getInstance();
  final bool viuOnboarding = prefs.getBool('viu_onboarding') ?? false;

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Color.fromARGB(0, 0, 0, 0),
      statusBarIconBrightness: Brightness.light,
    ),
  );

  runApp(MyApp(viuOnboarding: viuOnboarding));
}

class MyApp extends StatelessWidget {
  final bool viuOnboarding;
  const MyApp({super.key, required this.viuOnboarding});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Discente+',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: viuOnboarding ? const MyHomePage() : const OnboardingPage(),
    );
  }
}