import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../models/medicine.dart';
import '../screens/edit_screen.dart';
import '../services/app_state.dart';
import 'medicine_card.dart';

Future<void> showDetailSheet(BuildContext context, AppState state, String id) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (_) => ListenableBuilder(
      listenable: state,
      builder: (sheetContext, _) {
        final m = state.byId(id);
        if (m == null) return const SizedBox.shrink();
        return _DetailSheet(state: state, medicine: m);
      },
    ),
  );
}

class _DetailSheet extends StatelessWidget {
  const _DetailSheet({required this.state, required this.medicine});

  final AppState state;
  final Medicine medicine;

  Future<double?> _askNumber(
      BuildContext context, String title, String label, String initial) {
    final s = S.of(context);
    final controller = TextEditingController(text: initial);
    final formKey = GlobalKey<FormState>();
    return showDialog<double>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: label),
            validator: (v) =>
                parseCount(v) == null ? s.t('invalidNumber') : null,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(s.t('cancel')),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.of(dialogContext).pop(parseCount(controller.text));
              }
            },
            child: Text(s.t('save')),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final s = S.of(context);
    final navigator = Navigator.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(s.t('deleteConfirm', {'name': medicine.name})),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(s.t('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(s.t('delete')),
          ),
        ],
      ),
    );
    if (ok == true) {
      navigator.pop();
      await state.remove(medicine.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final m = medicine;
    final now = DateTime.now();
    final color = statusColor(context, m.status(now));
    final out = m.runOutDate(now);
    final left = m.remaining(now);

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.only(
          left: 8,
          right: 8,
          bottom: MediaQuery.of(context).viewInsets.bottom + 8,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(m.name, style: theme.textTheme.headlineSmall),
                  if (m.note.isNotEmpty)
                    Text(m.note, style: theme.textTheme.bodyMedium),
                  const SizedBox(height: 8),
                  Text(
                    '${formatCount(left)} ${s.t('pillsLeft')}',
                    style: theme.textTheme.titleLarge?.copyWith(color: color),
                  ),
                  Text(
                    [
                      statusLabel(s, m, now),
                      if (m.perDay > 0)
                        s.t('perDay', {'n': formatCount(m.perDay)}),
                      if (out != null && left > 0)
                        s.t('runsOutOn', {
                          'date': MaterialLocalizations.of(context)
                              .formatMediumDate(out),
                        }),
                    ].join(' · '),
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            const Divider(),
            if (m.packSize > 0)
              ListTile(
                leading: const Icon(Icons.inventory_2_outlined),
                title:
                    Text(s.t('refillPack', {'n': formatCount(m.packSize)})),
                onTap: () => state.upsert(m.refill(m.packSize, DateTime.now())),
              ),
            ListTile(
              leading: const Icon(Icons.add_circle_outline),
              title: Text(s.t('otherAmount')),
              onTap: () async {
                final v = await _askNumber(
                    context, s.t('refill'), s.t('amount'), '');
                if (v != null && v > 0) {
                  await state.upsert(m.refill(v, DateTime.now()));
                }
              },
            ),
            if (m.perDose > 0)
              ListTile(
                leading: const Icon(Icons.check_circle_outline),
                title: Text(s.t('tookDose', {'n': formatCount(m.perDose)})),
                enabled: left > 0,
                onTap: () => state.upsert(m.takeDose(DateTime.now())),
              ),
            ListTile(
              leading: const Icon(Icons.calculate_outlined),
              title: Text(s.t('adjustCount')),
              onTap: () async {
                final v = await _askNumber(context, s.t('adjustCount'),
                    s.t('pillsInStock'), formatCount(left));
                if (v != null) {
                  await state.upsert(m.withCount(v, DateTime.now()));
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: Text(s.t('editMedicine')),
              onTap: () {
                final navigator = Navigator.of(context);
                navigator.pop();
                navigator.push(MaterialPageRoute<void>(
                  builder: (_) => EditScreen(state: state, existing: m),
                ));
              },
            ),
            ListTile(
              leading: Icon(Icons.delete_outline,
                  color: theme.colorScheme.error),
              title: Text(s.t('delete'),
                  style: TextStyle(color: theme.colorScheme.error)),
              onTap: () => _confirmDelete(context),
            ),
          ],
        ),
      ),
    );
  }
}
