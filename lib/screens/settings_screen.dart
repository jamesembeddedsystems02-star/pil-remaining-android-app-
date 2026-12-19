import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../services/app_state.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.state});

  final AppState state;

  Future<void> _pickLanguage(BuildContext context) async {
    final s = S.of(context);
    // An empty string stands for "follow the phone language".
    final picked = await showDialog<String>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: Text(s.t('language')),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.of(dialogContext).pop(''),
            child: Text(s.t('systemLanguage')),
          ),
          for (final code in S.supported)
            SimpleDialogOption(
              onPressed: () => Navigator.of(dialogContext).pop(code),
              child: Text(S.languageNames[code]!),
            ),
        ],
      ),
    );
    if (picked == null) return;
    await state.setLocale(picked.isEmpty ? null : picked);
  }

  Future<void> _pickTime(BuildContext context) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: state.alertHour, minute: 0),
    );
    if (picked != null) await state.setAlertHour(picked.hour);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final s = S.of(context);
        final code = state.localeCode;
        return Scaffold(
          appBar: AppBar(title: Text(s.t('settings'))),
          body: ListView(
            children: [
              ListTile(
                leading: const Icon(Icons.language),
                title: Text(s.t('language')),
                subtitle: Text(code == null
                    ? s.t('systemLanguage')
                    : S.languageNames[code] ?? code),
                onTap: () => _pickLanguage(context),
              ),
              ListTile(
                leading: const Icon(Icons.notifications_outlined),
                title: Text(s.t('alertTime')),
                subtitle: Text(MaterialLocalizations.of(context)
                    .formatTimeOfDay(
                        TimeOfDay(hour: state.alertHour, minute: 0))),
                onTap: () => _pickTime(context),
              ),
              const Divider(),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  s.t('disclaimer'),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
