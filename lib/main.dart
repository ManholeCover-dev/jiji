import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'data/repository.dart';
import 'pages/home_shell.dart';
import 'pages/province_picker_page.dart';
import 'state/app_state.dart';
import 'theme/theme.dart';
import 'widgets/seal.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  runApp(const JijiApp());
}

class JijiApp extends StatefulWidget {
  const JijiApp({super.key});

  @override
  State<JijiApp> createState() => _JijiAppState();
}

class _JijiAppState extends State<JijiApp> {
  late final AppState _state = AppState(JijiRepository())..init();

  @override
  void dispose() {
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _state,
      builder: (_, __) {
        return MaterialApp(
          title: '绩记',
          debugShowCheckedModeBanner: false,
          theme: buildJijiTheme(dark: false),
          darkTheme: buildJijiTheme(dark: true),
          themeMode: _state.darkMode ? ThemeMode.dark : ThemeMode.light,
          home: _state.loading
              ? const _BootSplash()
              : _state.hasProfile
                  ? HomeShell(state: _state)
                  : ProvincePickerPage(
                      onDone: (p) => _state.updateProfile(p),
                    ),
        );
      },
    );
  }
}

/// 启动画面：印章落纸。
///
/// 这是产品的第一印象，值得单独打磨。
class _BootSplash extends StatefulWidget {
  const _BootSplash();

  @override
  State<_BootSplash> createState() => _BootSplashState();
}

class _BootSplashState extends State<_BootSplash> {
  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AnimatedSeal(size: 96),
            const SizedBox(height: 24),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 700),
              builder: (_, t, __) => Opacity(
                opacity: t,
                child: Transform.translate(
                  offset: Offset(0, (1 - t) * 8),
                  child: const Text(
                    '绩记',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 6,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
