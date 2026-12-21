import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'pages/home_page.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    const background = Color(0xfff5f6fa);
    const primary = Color(0xff5847dd);
    final scheme = ColorScheme.fromSeed(seedColor: primary).copyWith(
      primary: primary,
      surface: Colors.white,
      onSurface: const Color(0xff191b30),
      onSurfaceVariant: const Color(0xff62657b),
    );
    return MaterialApp(
      title: "Xhesica's Todo App",
      debugShowCheckedModeBanner: false,
      locale: const Locale('zh', 'CN'),
      supportedLocales: const [Locale('zh', 'CN')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ThemeData(
        colorScheme: scheme,
        scaffoldBackgroundColor: background,
        appBarTheme: const AppBarTheme(
          backgroundColor: background,
          scrolledUnderElevation: 0,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      home: const MyHomePage(title: '任务日志'),
    );
  }
}
