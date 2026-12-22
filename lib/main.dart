import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'pages/home_page.dart';
import 'widgets/panel_style.dart';

void main() {
  LicenseRegistry.addLicense(() async* {
    final license = await rootBundle.loadString(
      'assets/fonts/ChakraPetch-OFL.txt',
    );
    yield LicenseEntryWithLineBreaks(['Chakra Petch'], license);
    final smiley = await rootBundle.loadString(
      'assets/fonts/SmileySans-OFL.txt',
    );
    yield LicenseEntryWithLineBreaks(['得意黑 Smiley Sans'], smiley);
  });
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    const background = PanelStyle.background;
    final scheme = ColorScheme.fromSeed(
      seedColor: PanelStyle.mint,
      brightness: Brightness.dark,
    ).copyWith(
      primary: PanelStyle.mint,
      onPrimary: const Color(0xff08231b),
      surface: PanelStyle.surface,
      onSurface: PanelStyle.text,
      onSurfaceVariant: PanelStyle.muted,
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
          fillColor: scheme.surface,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      home: const MyHomePage(title: '任务面板'),
    );
  }
}
