import 'package:flutter_test/flutter_test.dart';
import 'package:pills_remaining/l10n/strings.dart';
import 'package:pills_remaining/models/medicine.dart';
import 'package:pills_remaining/services/notifier.dart';

Medicine med({
  double stock = 30,
  double perDose = 1,
  int timesPerDay = 2,
  bool autoDeduct = true,
  int alertDays = 7,
}) =>
    Medicine(
      id: 'a',
      name: 'Test',
      stock: stock,
      stockDate: DateTime(2026, 1, 1, 15),
      perDose: perDose,
      timesPerDay: timesPerDay,
      autoDeduct: autoDeduct,
      alertDays: alertDays,
    );

void main() {
  test('counts down by the daily amount per calendar day', () {
    final m = med();
    expect(m.remaining(DateTime(2026, 1, 1, 23)), 30);
    expect(m.remaining(DateTime(2026, 1, 2, 0, 5)), 28);
    expect(m.remaining(DateTime(2026, 1, 6, 9)), 20);
    expect(m.remaining(DateTime(2026, 3, 1)), 0);
  });

  test('days left and run-out date', () {
    final m = med();
    final now = DateTime(2026, 1, 1, 15);
    expect(m.daysLeft(now), 15);
    expect(m.runOutDate(now), DateTime(2026, 1, 16));
    expect(m.lowDate(now), DateTime(2026, 1, 9));
    expect(m.daysLeft(DateTime(2026, 1, 6)), 10);
  });

  test('status thresholds', () {
    final m = med();
    expect(m.status(DateTime(2026, 1, 1)), StockStatus.ok);
    expect(m.status(DateTime(2026, 1, 8)), StockStatus.ok); // 8 days left
    expect(m.status(DateTime(2026, 1, 9)), StockStatus.low); // 7 days left
    expect(m.status(DateTime(2026, 1, 16)), StockStatus.empty);
  });

  test('manual medicine does not count down, as-needed has no days left', () {
    final manual = med(autoDeduct: false);
    expect(manual.remaining(DateTime(2026, 2, 1)), 30);
    final asNeeded = med(timesPerDay: 0);
    expect(asNeeded.daysLeft(DateTime(2026, 2, 1)), isNull);
    expect(asNeeded.remaining(DateTime(2026, 2, 1)), 30);
    expect(asNeeded.status(DateTime(2026, 2, 1)), StockStatus.ok);
  });

  test('refill, dose and recount restart the count from today', () {
    final now = DateTime(2026, 1, 6, 9);
    final m = med(); // 20 left on Jan 6
    final refilled = m.refill(30, now);
    expect(refilled.remaining(now), 50);
    expect(refilled.remaining(DateTime(2026, 1, 7)), 48);
    expect(m.takeDose(now).remaining(now), 19);
    expect(m.withCount(5, now).remaining(now), 5);
    expect(med(stock: 0.5).takeDose(now).remaining(now), 0);
  });

  test('half pills and json round trip', () {
    final m = med(stock: 10, perDose: 0.5, timesPerDay: 1);
    expect(m.daysLeft(DateTime(2026, 1, 1)), 20);
    final back = Medicine.fromJson(m.toJson());
    expect(back.stock, 10);
    expect(back.perDose, 0.5);
    expect(back.stockDate, m.stockDate);
    expect(formatCount(12), '12');
    expect(formatCount(12.5), '12.5');
    expect(parseCount('1,5'), 1.5);
    expect(parseCount('-1'), isNull);
    expect(parseCount('abc'), isNull);
  });

  test('plans one low alert and one run-out alert', () {
    final now = DateTime(2026, 1, 1, 15);
    final alerts = planAlerts([med()], 9, S('en'), now);
    expect(alerts.length, 2);
    expect(alerts[0].when, DateTime(2026, 1, 9, 9));
    expect(alerts[0].body, contains('7'));
    expect(alerts[1].when, DateTime(2026, 1, 16, 9));
    // Already low: only the run-out alert remains in the future.
    final later = planAlerts([med()], 9, S('en'), DateTime(2026, 1, 12, 15));
    expect(later.length, 1);
    expect(later[0].when, DateTime(2026, 1, 16, 9));
    expect(planAlerts([med(timesPerDay: 0)], 9, S('en'), now), isEmpty);
  });

  test('every language defines every key', () {
    final keys = <String>[
      'appTitle', 'pillsLeft', 'daysLeft', 'runsOutOn', 'refillPack',
      'tookDose', 'notifLowTitle', 'notifOutBody', 'disclaimer', 'allGood',
    ];
    for (final code in S.supported) {
      for (final k in keys) {
        expect(S(code).t(k), isNot(k), reason: '$code/$k');
      }
    }
    expect(S('fr').code, 'en');
  });
}
