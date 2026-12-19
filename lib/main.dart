import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'l10n/strings.dart';
import 'screens/home_screen.dart';
import 'services/app_state.dart';
import 'services/notifier.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final notifier = LocalNotifier();
  await notifier.init();
  final state = AppState(prefs, notifier);
  state.syncAlerts();
  runApp(PillsApp(state: state));
}

class PillsApp extends StatelessWidget {
  const PillsApp({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final code = state.localeCode;
        return MaterialApp(
          onGenerateTitle: (context) => S.of(context).t('appTitle'),
          debugShowCheckedModeBanner: false,
          locale: code == null ? null : Locale(code),
          supportedLocales: [for (final c in S.supported) Locale(c)],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          theme: ThemeData(
            colorSchemeSeed: const Color(0xFF00796B),
            brightness: Brightness.light,
            useMaterial3: true,
          ),
          darkTheme: ThemeData(
            colorSchemeSeed: const Color(0xFF00796B),
            brightness: Brightness.dark,
            useMaterial3: true,
          ),
          home: HomeScreen(state: state),
        );
      },
    );
  }
}
