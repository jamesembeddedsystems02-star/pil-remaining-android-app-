import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/strings.dart';
import '../models/medicine.dart';
import 'notifier.dart';

/// Holds the medicine list and settings, persists them on the device and
/// keeps the scheduled alerts in step with the data.
class AppState extends ChangeNotifier {
  AppState(this._prefs, this.notifier) {
    _load();
  }

  final SharedPreferences _prefs;
  final StockNotifier notifier;

  static const _kMedicines = 'medicines';
  static const _kLocale = 'locale';
  static const _kAlertHour = 'alertHour';

  List<Medicine> _medicines = [];
  String? localeCode;
  int alertHour = 9;

  /// Most urgent first.
  List<Medicine> sorted(DateTime now) {
    final list = [..._medicines];
    list.sort((a, b) {
      final da = a.daysLeft(now) ?? 1 << 30;
      final db = b.daysLeft(now) ?? 1 << 30;
      if (da != db) return da.compareTo(db);
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return list;
  }

  int needRefill(DateTime now) =>
      _medicines.where((m) => m.status(now) != StockStatus.ok).length;

  Medicine? byId(String id) {
    for (final m in _medicines) {
      if (m.id == id) return m;
    }
    return null;
  }

  void _load() {
    localeCode = _prefs.getString(_kLocale);
    alertHour = _prefs.getInt(_kAlertHour) ?? 9;
    final raw = _prefs.getString(_kMedicines);
    if (raw == null) return;
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      _medicines = [
        for (final e in list) Medicine.fromJson(e as Map<String, dynamic>)
      ];
    } catch (_) {
      _medicines = [];
    }
  }

  S get _strings => S(localeCode ??
      WidgetsBinding.instance.platformDispatcher.locale.languageCode);

  Future<void> syncAlerts() =>
      notifier.reschedule(_medicines, alertHour, _strings);

  Future<void> _commit() async {
    notifyListeners();
    await _prefs.setString(
        _kMedicines, jsonEncode([for (final m in _medicines) m.toJson()]));
    await syncAlerts();
  }

  Future<void> upsert(Medicine m) async {
    final i = _medicines.indexWhere((e) => e.id == m.id);
    if (i >= 0) {
      _medicines[i] = m;
    } else {
      _medicines.add(m);
      await notifier.requestPermission();
    }
    await _commit();
  }

  Future<void> remove(String id) async {
    _medicines.removeWhere((e) => e.id == id);
    await _commit();
  }

  Future<void> setLocale(String? code) async {
    localeCode = code;
    notifyListeners();
    if (code == null) {
      await _prefs.remove(_kLocale);
    } else {
      await _prefs.setString(_kLocale, code);
    }
    await syncAlerts();
  }

  Future<void> setAlertHour(int hour) async {
    alertHour = hour;
    notifyListeners();
    await _prefs.setInt(_kAlertHour, hour);
    await syncAlerts();
  }
}
