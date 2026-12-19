import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../models/medicine.dart';
import '../services/app_state.dart';

class EditScreen extends StatefulWidget {
  const EditScreen({super.key, required this.state, this.existing});

  final AppState state;
  final Medicine? existing;

  @override
  State<EditScreen> createState() => _EditScreenState();
}

class _EditScreenState extends State<EditScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _note;
  late final TextEditingController _stock;
  late final TextEditingController _perDose;
  late final TextEditingController _times;
  late final TextEditingController _pack;
  late final TextEditingController _alertDays;
  late bool _auto;

  @override
  void initState() {
    super.initState();
    final m = widget.existing;
    final now = DateTime.now();
    _name = TextEditingController(text: m?.name ?? '');
    _note = TextEditingController(text: m?.note ?? '');
    _stock = TextEditingController(
        text: m == null ? '' : formatCount(m.remaining(now)));
    _perDose = TextEditingController(text: formatCount(m?.perDose ?? 1));
    _times = TextEditingController(text: '${m?.timesPerDay ?? 1}');
    _pack = TextEditingController(text: formatCount(m?.packSize ?? 30));
    _alertDays = TextEditingController(text: '${m?.alertDays ?? 7}');
    _auto = m?.autoDeduct ?? true;
  }

  @override
  void dispose() {
    for (final c in [_name, _note, _stock, _perDose, _times, _pack, _alertDays]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final now = DateTime.now();
    final old = widget.existing;
    final medicine = Medicine(
      id: old?.id ?? now.microsecondsSinceEpoch.toString(),
      name: _name.text.trim(),
      note: _note.text.trim(),
      stock: parseCount(_stock.text)!,
      stockDate: now,
      perDose: parseCount(_perDose.text)!,
      timesPerDay: int.parse(_times.text.trim()),
      autoDeduct: _auto,
      alertDays: int.parse(_alertDays.text.trim()),
      packSize: parseCount(_pack.text)!,
    );
    final navigator = Navigator.of(context);
    await widget.state.upsert(medicine);
    navigator.pop();
  }

  String? _number(S s, String? v) =>
      parseCount(v) == null ? s.t('invalidNumber') : null;

  String? _whole(S s, String? v, int max) {
    final n = int.tryParse((v ?? '').trim());
    return (n == null || n < 0 || n > max) ? s.t('invalidNumber') : null;
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    const decimal = TextInputType.numberWithOptions(decimal: true);
    const gap = SizedBox(height: 16);

    return Scaffold(
      appBar: AppBar(
        title: Text(
            s.t(widget.existing == null ? 'addMedicine' : 'editMedicine')),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: s.t('name'),
                hintText: s.t('nameHint'),
                border: const OutlineInputBorder(),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? s.t('required') : null,
            ),
            gap,
            TextFormField(
              controller: _note,
              decoration: InputDecoration(
                labelText: s.t('note'),
                hintText: s.t('noteHint'),
                border: const OutlineInputBorder(),
              ),
            ),
            gap,
            TextFormField(
              controller: _stock,
              keyboardType: decimal,
              decoration: InputDecoration(
                labelText: s.t('pillsInStock'),
                border: const OutlineInputBorder(),
              ),
              validator: (v) => _number(s, v),
            ),
            gap,
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _perDose,
                    keyboardType: decimal,
                    decoration: InputDecoration(
                      labelText: s.t('pillsPerDose'),
                      border: const OutlineInputBorder(),
                    ),
                    validator: (v) => _number(s, v),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _times,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: s.t('timesPerDay'),
                      border: const OutlineInputBorder(),
                    ),
                    validator: (v) => _whole(s, v, 24),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(top: 6, left: 4),
              child: Text(s.t('timesPerDayHelp'),
                  style: Theme.of(context).textTheme.bodySmall),
            ),
            gap,
            TextFormField(
              controller: _pack,
              keyboardType: decimal,
              decoration: InputDecoration(
                labelText: s.t('packSize'),
                border: const OutlineInputBorder(),
              ),
              validator: (v) => _number(s, v),
            ),
            gap,
            TextFormField(
              controller: _alertDays,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: s.t('alertDays'),
                border: const OutlineInputBorder(),
              ),
              validator: (v) => _whole(s, v, 365),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(s.t('autoDeduct')),
              subtitle: Text(s.t('autoDeductHelp')),
              value: _auto,
              onChanged: (v) => setState(() => _auto = v),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.check),
              label: Text(s.t('save')),
            ),
          ],
          ),
        ),
      ),
    );
  }
}
