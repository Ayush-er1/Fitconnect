import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/cupertino.dart' show CupertinoScrollBehavior;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/core.dart';
import 'data/data.dart';
import 'features/auth/lightning_intro.dart';
import 'firebase_options.dart';
import 'router/router.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: AppColors.bg,
    systemNavigationBarIconBrightness: Brightness.light,
  ));
  // show the intro
  runApp(const _Boot());
}

// Plays the lightning intro while Firebase load.
class _Boot extends StatefulWidget {
  const _Boot();
  @override
  State<_Boot> createState() => _BootState();
}

class _BootState extends State<_Boot> {
  SharedPreferences? _prefs;
  bool _introDone = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    final p = await SharedPreferences.getInstance();
    if (mounted) setState(() => _prefs = p);
  }

  @override
  Widget build(BuildContext context) {
    if (_prefs != null && _introDone) return _Root(prefs: _prefs!);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      home: LightningIntro(onDone: () {
        introDone.value = true;
        setState(() => _introDone = true);
      }),
    );
  }
}

//Rebuilds all providers whenever the signin user changes, 
class _Root extends StatelessWidget {
  const _Root({required this.prefs});
  final SharedPreferences prefs;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const ColoredBox(color: AppColors.bg);
        }
        return ProviderScope(
          key: ValueKey(snap.data?.uid ?? 'signed-out'),
          overrides: [sharedPrefsProvider.overrideWithValue(prefs)],
          child: const FitConnectApp(),
        );
      },
    );
  }
}

class FitConnectApp extends ConsumerWidget {
  const FitConnectApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: AppInfo.name,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      scrollBehavior: const CupertinoScrollBehavior(),
      routerConfig: ref.watch(routerProvider),
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        return MediaQuery(
          data: mq.copyWith(
            textScaler: mq.textScaler.clamp(minScaleFactor: 0.9, maxScaleFactor: 0.9),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
