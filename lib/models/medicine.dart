import 'dart:math' as math;

enum StockStatus { ok, low, empty }

/// One medicine and its stock.
///
/// The stock is stored as a count taken on [stockDate]. With [autoDeduct] on,
/// the remaining amount is derived from the days elapsed since then, so nothing
/// has to run in the background to keep the count current.
class Medicine {
  const Medicine({
    required this.id,
    required this.name,
    this.note = '',
    required this.stock,
    required this.stockDate,
    this.perDose = 1,
    this.timesPerDay = 1,
    this.autoDeduct = true,
    this.alertDays = 7,
    this.packSize = 30,
  });

  final String id;
  final String name;
  final String note;
  final double stock;
  final DateTime stockDate;
  final double perDose;
  final int timesPerDay;
  final bool autoDeduct;
  final int alertDays;
  final double packSize;

  double get perDay => perDose * timesPerDay;

  static DateTime dayOf(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Whole calendar days between the stock count and [now] (DST safe).
  int daysElapsed(DateTime now) {
    final hours = dayOf(now).difference(dayOf(stockDate)).inHours;
    if (hours <= 0) return 0;
    return (hours / 24).round();
  }

  double remaining(DateTime now) {
    if (!autoDeduct) return math.max(0.0, stock);
    return math.max(0.0, stock - perDay * daysElapsed(now));
  }

  /// Full days of doses left, or null when no daily use is set.
  int? daysLeft(DateTime now) {
    if (perDay <= 0) return null;
    return (remaining(now) / perDay + 1e-9).floor();
  }

  /// First day on which there is not enough left for a full day of doses.
  DateTime? runOutDate(DateTime now) {
    final d = daysLeft(now);
    if (d == null) return null;
    return DateTime(now.year, now.month, now.day + d);
  }

  /// Day on which the low-stock warning becomes due.
  DateTime? lowDate(DateTime now) {
    final d = daysLeft(now);
    if (d == null) return null;
    return DateTime(now.year, now.month, now.day + math.max(0, d - alertDays));
  }

  StockStatus status(DateTime now) {
    final left = remaining(now);
    final d = daysLeft(now);
    if (left <= 0 || (d != null && d <= 0)) return StockStatus.empty;
    if (d != null && d <= alertDays) return StockStatus.low;
    return StockStatus.ok;
  }

  /// Fraction of a pack that is left, for the progress bar.
  double fill(DateTime now) {
    final full = math.max(packSize, stock);
    if (full <= 0) return 0;
    return (remaining(now) / full).clamp(0.0, 1.0).toDouble();
  }

  Medicine withCount(double count, DateTime now) =>
      copyWith(stock: math.max(0.0, count), stockDate: now);

  Medicine refill(double amount, DateTime now) =>
      withCount(remaining(now) + amount, now);

  Medicine takeDose(DateTime now) => withCount(remaining(now) - perDose, now);

  Medicine copyWith({
    String? name,
    String? note,
    double? stock,
    DateTime? stockDate,
    double? perDose,
    int? timesPerDay,
    bool? autoDeduct,
    int? alertDays,
    double? packSize,
  }) {
    return Medicine(
      id: id,
      name: name ?? this.name,
      note: note ?? this.note,
      stock: stock ?? this.stock,
      stockDate: stockDate ?? this.stockDate,
      perDose: perDose ?? this.perDose,
      timesPerDay: timesPerDay ?? this.timesPerDay,
      autoDeduct: autoDeduct ?? this.autoDeduct,
      alertDays: alertDays ?? this.alertDays,
      packSize: packSize ?? this.packSize,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'note': note,
        'stock': stock,
        'stockDate': stockDate.toIso8601String(),
        'perDose': perDose,
        'timesPerDay': timesPerDay,
        'autoDeduct': autoDeduct,
        'alertDays': alertDays,
        'packSize': packSize,
      };

  static Medicine fromJson(Map<String, dynamic> j) => Medicine(
        id: j['id'] as String,
        name: j['name'] as String,
        note: (j['note'] as String?) ?? '',
        stock: (j['stock'] as num).toDouble(),
        stockDate: DateTime.parse(j['stockDate'] as String),
        perDose: ((j['perDose'] as num?) ?? 1).toDouble(),
        timesPerDay: ((j['timesPerDay'] as num?) ?? 1).toInt(),
        autoDeduct: (j['autoDeduct'] as bool?) ?? true,
        alertDays: ((j['alertDays'] as num?) ?? 7).toInt(),
        packSize: ((j['packSize'] as num?) ?? 30).toDouble(),
      );
}

/// "12" for whole numbers, "12.5" otherwise.
String formatCount(double v) {
  if (v == v.roundToDouble()) return v.toInt().toString();
  return v.toStringAsFixed(1);
}

/// Parses user input, accepting both "1.5" and "1,5".
double? parseCount(String? text) {
  if (text == null) return null;
  final v = double.tryParse(text.trim().replaceAll(',', '.'));
  if (v == null || v.isNaN || v.isInfinite || v < 0) return null;
  return v;
}
