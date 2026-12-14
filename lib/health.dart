import 'dart:math';
import 'models.dart';

/// Simplified thresholds for EDUCATIONAL use only (not medical advice).
enum VitalLevel { normal, warning, critical }

VitalLevel worst(Iterable<VitalLevel> levels) => levels.fold<VitalLevel>(
    VitalLevel.normal, (a, b) => b.index > a.index ? b : a);

VitalLevel levelHr(int v) {
  if (v < 50 || v > 130) return VitalLevel.critical;
  if (v < 60 || v > 100) return VitalLevel.warning;
  return VitalLevel.normal;
}

VitalLevel levelBp(int sys, int dia) {
  if (sys > 180 || sys < 80 || dia > 110) return VitalLevel.critical;
  if (sys >= 140 || sys < 90 || dia >= 90) return VitalLevel.warning;
  return VitalLevel.normal;
}

VitalLevel levelSpo2(int v) {
  if (v < 90) return VitalLevel.critical;
  if (v < 95) return VitalLevel.warning;
  return VitalLevel.normal;
}

VitalLevel levelTemp(double v) {
  if (v > 39 || v < 35) return VitalLevel.critical;
  if (v > 37.5 || v < 36) return VitalLevel.warning;
  return VitalLevel.normal;
}

VitalLevel levelGlucose(int v) {
  if (v < 54 || v > 300) return VitalLevel.critical;
  if (v < 70 || v > 180) return VitalLevel.warning;
  return VitalLevel.normal;
}

VitalLevel assess(Vital v) => worst([
      levelHr(v.hr),
      levelBp(v.sys, v.dia),
      levelSpo2(v.spo2),
      levelTemp(v.temp),
      if (v.glucose != null) levelGlucose(v.glucose!),
    ]);

/// Names of the parameters that are outside the normal range.
List<String> flagged(Vital v) => [
      if (levelHr(v.hr) != VitalLevel.normal) 'Heart rate',
      if (levelBp(v.sys, v.dia) != VitalLevel.normal) 'Blood pressure',
      if (levelSpo2(v.spo2) != VitalLevel.normal) 'Oxygen saturation',
      if (levelTemp(v.temp) != VitalLevel.normal) 'Temperature',
      if (v.glucose != null && levelGlucose(v.glucose!) != VitalLevel.normal)
        'Blood glucose',
    ];

String statusLabel(VitalLevel? l) {
  switch (l) {
    case VitalLevel.normal:
      return 'Stable';
    case VitalLevel.warning:
      return 'Under Care';
    case VitalLevel.critical:
      return 'Critical';
    case null:
      return 'No data';
  }
}

/// Simulates a new sensor reading close to the previous one (demo data).
Vital simulateNext(String patientId, Vital? last) {
  final r = Random();
  int step(int base, int spread, int lo, int hi) =>
      (base + r.nextInt(spread * 2 + 1) - spread).clamp(lo, hi).toInt();
  final t = ((last?.temp ?? 36.8) + (r.nextInt(5) - 2) / 10)
      .clamp(35.0, 40.0)
      .toDouble();
  return Vital(
    id: '',
    patientId: patientId,
    at: DateTime.now(),
    hr: step(last?.hr ?? 75, 3, 40, 160),
    sys: step(last?.sys ?? 120, 3, 70, 200),
    dia: step(last?.dia ?? 78, 2, 40, 120),
    spo2: step(last?.spo2 ?? 97, 1, 80, 100),
    temp: double.parse(t.toStringAsFixed(1)),
    glucose: step(last?.glucose ?? 95, 4, 40, 350),
  );
}
