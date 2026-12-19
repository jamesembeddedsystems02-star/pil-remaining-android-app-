import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../models/medicine.dart';

Color statusColor(BuildContext context, StockStatus status) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  switch (status) {
    case StockStatus.ok:
      return dark ? const Color(0xFF81C784) : const Color(0xFF2E7D32);
    case StockStatus.low:
      return dark ? const Color(0xFFFFB74D) : const Color(0xFFE65100);
    case StockStatus.empty:
      return dark ? const Color(0xFFEF9A9A) : const Color(0xFFC62828);
  }
}

/// Short status text such as "12 days left" or "Out of stock".
String statusLabel(S s, Medicine m, DateTime now) {
  final days = m.daysLeft(now);
  if (m.remaining(now) <= 0) return s.t('outOfStock');
  if (days == null) return s.t('asNeeded');
  return s.daysLeft(days);
}

class MedicineCard extends StatelessWidget {
  const MedicineCard({
    super.key,
    required this.medicine,
    required this.now,
    required this.onTap,
  });

  final Medicine medicine;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final m = medicine;
    final status = m.status(now);
    final color = statusColor(context, status);
    final out = m.runOutDate(now);
    final left = m.remaining(now);

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(m.name, style: theme.textTheme.titleMedium),
                        if (m.note.isNotEmpty)
                          Text(m.note, style: theme.textTheme.bodySmall),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: color.withAlpha(36),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      statusLabel(s, m, now),
                      style: theme.textTheme.labelLarge?.copyWith(color: color),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    formatCount(left),
                    style: theme.textTheme.displaySmall
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(s.t('pillsLeft'),
                        style: theme.textTheme.bodyMedium),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: m.fill(now),
                  minHeight: 8,
                  color: color,
                  backgroundColor: color.withAlpha(40),
                ),
              ),
              if (out != null && left > 0) ...[
                const SizedBox(height: 8),
                Text(
                  s.t('runsOutOn', {
                    'date': MaterialLocalizations.of(context)
                        .formatMediumDate(out),
                  }),
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
