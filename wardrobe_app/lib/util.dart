import 'dart:math';

import 'package:intl/intl.dart';

String newId() => '${DateTime.now().microsecondsSinceEpoch}${Random().nextInt(9999)}';

int nowMs() => DateTime.now().millisecondsSinceEpoch;

/// Whole days since [ms]; a large number when never.
int daysSince(int? ms) {
  if (ms == null) return 9999;
  return DateTime.now().difference(DateTime.fromMillisecondsSinceEpoch(ms)).inDays;
}

int dayKeyOf(DateTime d) => d.year * 10000 + d.month * 100 + d.day;

DateTime dayKeyToDate(int k) => DateTime(k ~/ 10000, (k ~/ 100) % 100, k % 100);

final NumberFormat _inr = NumberFormat.decimalPattern('en_IN');

String money(double v) => '₹${_inr.format(v.round())}';

String fmtDate(int ms) => DateFormat('d MMM yyyy').format(DateTime.fromMillisecondsSinceEpoch(ms));

String fmtDayKey(int k) {
  final d = dayKeyToDate(k);
  final today = DateTime.now();
  final t = DateTime(today.year, today.month, today.day);
  final diff = t.difference(DateTime(d.year, d.month, d.day)).inDays;
  if (diff == 0) return 'Today';
  if (diff == 1) return 'Yesterday';
  return DateFormat('EEE, d MMM').format(d);
}

String lastWornLabel(int? ms) {
  if (ms == null) return 'Never worn';
  final d = daysSince(ms);
  if (d == 0) return 'Worn today';
  if (d == 1) return 'Worn yesterday';
  if (d < 30) return 'Worn $d days ago';
  if (d < 365) return 'Worn ${d ~/ 30} mo ago';
  return 'Worn over a year ago';
}

String plural(int n, String one, [String? many]) => n == 1 ? '$n $one' : '$n ${many ?? '${one}s'}';
