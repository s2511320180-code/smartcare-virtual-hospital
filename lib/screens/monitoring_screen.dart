import 'dart:async';
import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../db.dart';
import '../health.dart';
import '../models.dart';
import '../state.dart';
import '../theme.dart';
import '../utils.dart';
import '../widgets/common.dart';

class MonitoringScreen extends StatefulWidget {
  final String? patientId;
  const MonitoringScreen({super.key, this.patientId});

  @override
  State<MonitoringScreen> createState() => _MonitoringScreenState();
}

class _MonitoringScreenState extends State<MonitoringScreen> {
  String? _pid;
  bool _auto = false;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  List<Patient> _candidates(Session s) {
    if (s.isPatient) {
      final p = Db.patientById(s.id);
      return p == null ? [] : [p];
    }
    final ids = Db.appointments(doctorId: s.id).map((a) => a.patientId).toSet();
    return ids.map(Db.patientById).whereType<Patient>().toList();
  }

  void _toggleAuto(bool on) {
    _timer?.cancel();
    setState(() => _auto = on);
    if (on) {
      _timer = Timer.periodic(const Duration(seconds: 3), (_) => _simulate());
    }
  }

  Future<void> _simulate() async {
    final pid = _pid;
    if (pid == null) return;
    await Db.addVital(simulateNext(pid, Db.latestVital(pid)));
    if (mounted) setState(() {});
  }

  Future<void> _manual() async {
    final pid = _pid;
    if (pid == null) return;
    final v = await showDialog<Vital>(
      context: context,
      builder: (_) => _ManualDialog(patientId: pid),
    );
    if (v == null) return;
    await Db.addVital(v);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final s = appState.session;
    if (s == null) {
      return const LockedPage(
          message: 'Please log in to view the patient monitoring dashboard.');
    }
    final patients = _candidates(s);
    if (patients.isEmpty) {
      return const LockedPage(
          message: 'No patients are assigned to you yet.', showLogin: false);
    }
    _pid ??= patients.any((p) => p.id == widget.patientId)
        ? widget.patientId
        : patients.first.id;
    final patient =
        patients.firstWhere((p) => p.id == _pid, orElse: () => patients.first);
    final readings = Db.vitalsFor(patient.id);
    final last = readings.isEmpty ? null : readings.last;
    final level = last == null ? null : assess(last);

    final header = AppCard(
      child: Wrap(
        spacing: 16,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const CircleAvatar(
            radius: 26,
            backgroundColor: AppColors.primary,
            child: Icon(Icons.person, color: Colors.white),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(patient.fullName,
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.w800)),
              Text('ID: ${patient.id}   Age: ${patient.age}',
                  style: const TextStyle(color: AppColors.muted)),
            ],
          ),
          const StatusChip(
              label: 'Simulated demo data', color: AppColors.primary),
          if (s.isDoctor && patients.length > 1)
            SizedBox(
              width: 240,
              child: DropdownButtonFormField<String>(
                initialValue: patient.id,
                isExpanded: true,
                decoration: fieldDeco('Select patient'),
                items: [
                  for (final p in patients)
                    DropdownMenuItem(
                        value: p.id, child: Text('${p.fullName} (${p.id})')),
                ],
                onChanged: (v) => setState(() => _pid = v),
              ),
            ),
        ],
      ),
    );

    final cards = last == null
        ? const AppCard(
            child: Text('No readings yet. Add a simulated or manual reading.',
                style: TextStyle(color: AppColors.muted)))
        : Wrap(spacing: 14, runSpacing: 14, children: [
            _VitalCard(Icons.favorite, 'Heart Rate', '${last.hr}', 'bpm',
                levelHr(last.hr)),
            _VitalCard(Icons.speed, 'Blood Pressure', '${last.sys}/${last.dia}',
                'mmHg', levelBp(last.sys, last.dia)),
            _VitalCard(Icons.air, 'Oxygen Saturation (SpO2)', '${last.spo2}',
                '%', levelSpo2(last.spo2)),
            _VitalCard(Icons.thermostat, 'Temperature', '${last.temp}', 'C',
                levelTemp(last.temp)),
            if (last.glucose != null)
              _VitalCard(Icons.water_drop, 'Blood Glucose', '${last.glucose}',
                  'mg/dL', levelGlucose(last.glucose!)),
          ]);

    final chart = AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SectionTitle('Real-Time Trends'),
        const SizedBox(height: 8),
        const Row(children: [
          _Legend('Heart rate (bpm)', AppColors.primary),
          SizedBox(width: 16),
          _Legend('Systolic BP (mmHg)', AppColors.red),
        ]),
        const SizedBox(height: 14),
        SizedBox(
          height: 240,
          child: readings.length < 2
              ? const Center(
                  child: Text('At least 2 readings are needed for the chart.',
                      style: TextStyle(color: AppColors.muted)))
              : _trend(readings),
        ),
      ]),
    );

    final status = AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SectionTitle('Health Status'),
        const SizedBox(height: 12),
        Row(children: [
          IconBadge(
              icon: level == VitalLevel.normal
                  ? Icons.check_circle
                  : Icons.warning_amber_rounded,
              color: levelColor(level),
              size: 52),
          const SizedBox(width: 12),
          Text(statusLabel(level),
              style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: levelColor(level))),
        ]),
        const SizedBox(height: 10),
        Text(
          last == null
              ? 'No data available.'
              : level == VitalLevel.normal
                  ? 'All vital signs are within the normal range.'
                  : 'Outside normal range: ${flagged(last).join(', ')}.',
        ),
        const SizedBox(height: 8),
        const Text(
          'Thresholds are simplified for educational use only and are not medical advice.',
          style: TextStyle(color: AppColors.muted, fontSize: 11),
        ),
      ]),
    );

    final controls = AppCard(
      child: Wrap(
        spacing: 14,
        runSpacing: 10,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Row(mainAxisSize: MainAxisSize.min, children: [
            Switch(value: _auto, onChanged: _toggleAuto),
            const Text('Auto-simulate sensor (every 3 s)'),
          ]),
          OutlinedButton.icon(
            style: outlinedStyle(),
            onPressed: _simulate,
            icon: const Icon(Icons.sensors),
            label: const Text('Add simulated reading'),
          ),
          FilledButton.icon(
            style: filledStyle(),
            onPressed: _manual,
            icon: const Icon(Icons.add),
            label: const Text('Add manual reading'),
          ),
        ],
      ),
    );

    final history = AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SectionTitle('Recent Readings'),
        const SizedBox(height: 8),
        if (readings.isEmpty)
          const Text('-', style: TextStyle(color: AppColors.muted))
        else
          for (final v in readings.reversed.take(6))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(children: [
                SizedBox(
                    width: 100,
                    child: Text('${fmtDate(v.at)}\n${fmtTime(v.at)}',
                        style: const TextStyle(fontSize: 11))),
                Expanded(
                  child: Text(
                      'HR ${v.hr} - BP ${v.sys}/${v.dia} - SpO2 ${v.spo2}% - ${v.temp} C',
                      style: const TextStyle(fontSize: 12)),
                ),
                StatusChip(
                    label: statusLabel(assess(v)),
                    color: levelColor(assess(v))),
              ]),
            ),
      ]),
    );

    return PageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Patient Monitoring Dashboard',
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
          const Text('Vital signs and health status',
              style: TextStyle(color: AppColors.muted)),
          const SizedBox(height: 16),
          header,
          const SizedBox(height: 16),
          cards,
          const SizedBox(height: 16),
          controls,
          const SizedBox(height: 16),
          LayoutBuilder(builder: (context, c) {
            if (c.maxWidth >= 900) {
              return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 2, child: chart),
                    const SizedBox(width: 16),
                    Expanded(
                        child: Column(children: [
                      status,
                      const SizedBox(height: 16),
                      history,
                    ])),
                  ]);
            }
            return Column(children: [
              chart,
              const SizedBox(height: 16),
              status,
              const SizedBox(height: 16),
              history,
            ]);
          }),
        ],
      ),
    );
  }

  Widget _trend(List<Vital> r) {
    final hrSpots = <FlSpot>[];
    final bpSpots = <FlSpot>[];
    final all = <int>[];
    for (var i = 0; i < r.length; i++) {
      hrSpots.add(FlSpot(i.toDouble(), r[i].hr.toDouble()));
      bpSpots.add(FlSpot(i.toDouble(), r[i].sys.toDouble()));
      all
        ..add(r[i].hr)
        ..add(r[i].sys);
    }
    final minY = ((all.reduce(math.min) / 10).floor() * 10 - 10).toDouble();
    final maxY = ((all.reduce(math.max) / 10).ceil() * 10 + 10).toDouble();
    final step = (r.length / 5).ceil();

    LineChartBarData line(List<FlSpot> spots, Color color) => LineChartBarData(
          spots: spots,
          isCurved: true,
          color: color,
          barWidth: 3,
          dotData: const FlDotData(show: false),
        );

    return LineChart(LineChartData(
      minY: minY,
      maxY: maxY,
      gridData: const FlGridData(show: true, drawVerticalLine: false),
      borderData: FlBorderData(show: false),
      titlesData: FlTitlesData(
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles:
            const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        leftTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: true, reservedSize: 40)),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 28,
            interval: 1,
            getTitlesWidget: (value, meta) {
              final i = value.toInt();
              if (value != i.toDouble() ||
                  i < 0 ||
                  i >= r.length ||
                  i % step != 0) {
                return const SizedBox.shrink();
              }
              return Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(fmtTime(r[i].at),
                    style: const TextStyle(fontSize: 10)),
              );
            },
          ),
        ),
      ),
      lineBarsData: [
        line(hrSpots, AppColors.primary),
        line(bpSpots, AppColors.red),
      ],
    ));
  }
}

class _VitalCard extends StatelessWidget {
  final IconData icon;
  final String label, value, unit;
  final VitalLevel level;
  const _VitalCard(this.icon, this.label, this.value, this.unit, this.level);

  @override
  Widget build(BuildContext context) {
    final color = levelColor(level);
    return SizedBox(
      width: 200,
      child: AppCard(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 6),
            Expanded(
              child: Text(label,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 12,
                      fontWeight: FontWeight.w600)),
            ),
          ]),
          const SizedBox(height: 8),
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(value,
                style: TextStyle(
                    fontSize: 30, fontWeight: FontWeight.w900, color: color)),
            const SizedBox(width: 4),
            Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Text(unit,
                  style: const TextStyle(color: AppColors.muted, fontSize: 12)),
            ),
          ]),
        ]),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  final String text;
  final Color color;
  const _Legend(this.text, this.color);

  @override
  Widget build(BuildContext context) =>
      Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 14, height: 4, color: color),
        const SizedBox(width: 6),
        Text(text, style: const TextStyle(fontSize: 12)),
      ]);
}

class _ManualDialog extends StatefulWidget {
  final String patientId;
  const _ManualDialog({required this.patientId});

  @override
  State<_ManualDialog> createState() => _ManualDialogState();
}

class _ManualDialogState extends State<_ManualDialog> {
  final _hr = TextEditingController(text: '75');
  final _sys = TextEditingController(text: '120');
  final _dia = TextEditingController(text: '80');
  final _spo2 = TextEditingController(text: '97');
  final _temp = TextEditingController(text: '36.8');
  final _glu = TextEditingController(text: '95');
  String? _error;

  @override
  void dispose() {
    for (final c in [_hr, _sys, _dia, _spo2, _temp, _glu]) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() {
    final hr = int.tryParse(_hr.text);
    final sys = int.tryParse(_sys.text);
    final dia = int.tryParse(_dia.text);
    final spo2 = int.tryParse(_spo2.text);
    final temp = double.tryParse(_temp.text);
    final glu = int.tryParse(_glu.text);
    if (hr == null ||
        sys == null ||
        dia == null ||
        spo2 == null ||
        temp == null) {
      setState(() => _error = 'Please enter valid numbers.');
      return;
    }
    if (hr < 20 ||
        hr > 250 ||
        sys < 50 ||
        sys > 260 ||
        dia < 30 ||
        dia > 160 ||
        spo2 < 50 ||
        spo2 > 100 ||
        temp < 30 ||
        temp > 45) {
      setState(
          () => _error = 'One of the values is outside a realistic range.');
      return;
    }
    Navigator.pop(
      context,
      Vital(
        id: '',
        patientId: widget.patientId,
        at: DateTime.now(),
        hr: hr,
        sys: sys,
        dia: dia,
        spo2: spo2,
        temp: temp,
        glucose: glu,
      ),
    );
  }

  Widget _f(TextEditingController c, String label) => SizedBox(
        width: 130,
        child: TextField(
          controller: c,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: fieldDeco(label),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add manual reading'),
      content: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Wrap(spacing: 10, runSpacing: 10, children: [
            _f(_hr, 'HR (bpm)'),
            _f(_spo2, 'SpO2 (%)'),
            _f(_sys, 'Systolic'),
            _f(_dia, 'Diastolic'),
            _f(_temp, 'Temp (C)'),
            _f(_glu, 'Glucose'),
          ]),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child:
                  Text(_error!, style: const TextStyle(color: AppColors.red)),
            ),
        ]),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel')),
        FilledButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}
