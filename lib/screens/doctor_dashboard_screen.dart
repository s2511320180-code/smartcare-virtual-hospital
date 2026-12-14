import 'package:flutter/material.dart';
import '../db.dart';
import '../health.dart';
import '../models.dart';
import '../state.dart';
import '../theme.dart';
import '../utils.dart';
import '../widgets/common.dart';

class DoctorDashboardScreen extends StatefulWidget {
  const DoctorDashboardScreen({super.key});

  @override
  State<DoctorDashboardScreen> createState() => _DoctorDashboardScreenState();
}

class _DoctorDashboardScreenState extends State<DoctorDashboardScreen> {
  String _section = 'overview'; // overview | patients | appointments | requests

  static const _sections = <(String, String, IconData)>[
    ('overview', 'Dashboard', Icons.dashboard_outlined),
    ('patients', 'Patients', Icons.groups_outlined),
    ('appointments', 'Appointments', Icons.event_note_outlined),
    ('requests', 'Consultation Requests', Icons.forum_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    final s = appState.session;
    if (s == null || !s.isDoctor) {
      return const LockedPage(
          message: 'The doctor dashboard is available to doctor accounts only.');
    }
    final doctor = Db.doctorById(s.id);
    final dep = doctor == null ? null : Db.departmentById(doctor.departmentId);

    final apps = Db.appointments(doctorId: s.id);
    final patientIds = apps.map((a) => a.patientId).toSet();
    final patients =
        patientIds.map(Db.patientById).whereType<Patient>().toList();
    final today = ymd(DateTime.now());
    final todays =
        apps.where((a) => a.date == today && a.status != kCancelled).toList();
    final upcoming = apps
        .where((a) =>
            a.status != kCancelled &&
            a.status != kCompleted &&
            a.date.compareTo(today) >= 0)
        .toList();
    final requests = apps.where((a) => a.status == kPending).toList();
    final monitored =
        patients.where((p) => Db.latestVital(p.id) != null).toList();

    final width = MediaQuery.of(context).size.width;
    final wide = width >= 920;

    final stats = Wrap(spacing: 14, runSpacing: 14, children: [
      _Stat(Icons.groups, '${patients.length}', 'Patients', AppColors.primary),
      _Stat(Icons.event, '${todays.length}', 'Appointments Today', AppColors.green),
      _Stat(Icons.forum, '${requests.length}', 'Consultation Requests',
          AppColors.orange),
      _Stat(Icons.monitor_heart, '${monitored.length}', 'Monitored Patients',
          AppColors.red),
    ]);

    Widget patientsPanel() => _Panel(
          title: 'Patient List',
          child: patients.isEmpty
              ? const _Empty('No patients yet.')
              : Column(children: [
                  const _HeaderRow(['ID', 'Patient Name', 'Age', 'Status']),
                  for (final p in patients) _patientRow(p),
                ]),
        );

    Widget appointmentsPanel() => _Panel(
          title: _section == 'appointments'
              ? 'Upcoming Appointments'
              : 'Appointments',
          child: upcoming.isEmpty
              ? const _Empty('No upcoming appointments.')
              : Column(children: [
                  for (final a in (_section == 'overview' ? todays : upcoming))
                    _appointmentRow(a),
                  if (_section == 'overview' && todays.isEmpty)
                    const _Empty('No appointments today.'),
                ]),
        );

    Widget requestsPanel() => _Panel(
          title: 'Consultation Requests',
          child: requests.isEmpty
              ? const _Empty('No pending requests.')
              : Column(children: [for (final a in requests) _requestRow(a)]),
        );

    Widget monitoringPanel() {
      Patient? worstP;
      Vital? worstV;
      for (final p in monitored) {
        final v = Db.latestVital(p.id)!;
        if (worstV == null || assess(v).index > assess(worstV).index) {
          worstP = p;
          worstV = v;
        }
      }
      return _Panel(
        title: 'Monitoring Information',
        trailing: TextButton(
          onPressed: () => Navigator.pushReplacementNamed(context, '/monitoring'),
          child: const Text('View All'),
        ),
        child: worstP == null || worstV == null
            ? const _Empty('No readings yet.')
            : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(
                    child: Text('${worstP.fullName} (${worstP.id})',
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                  ),
                  StatusChip(
                      label: statusLabel(assess(worstV)),
                      color: levelColor(assess(worstV))),
                ]),
                const SizedBox(height: 12),
                Wrap(spacing: 10, runSpacing: 10, children: [
                  _Mini('HR', '${worstV.hr} bpm', levelColor(levelHr(worstV.hr))),
                  _Mini('BP', '${worstV.sys}/${worstV.dia}',
                      levelColor(levelBp(worstV.sys, worstV.dia))),
                  _Mini('SpO2', '${worstV.spo2} %',
                      levelColor(levelSpo2(worstV.spo2))),
                  _Mini('Temp', '${worstV.temp} C',
                      levelColor(levelTemp(worstV.temp))),
                ]),
              ]),
      );
    }

    Widget content;
    if (_section == 'patients') {
      content = patientsPanel();
    } else if (_section == 'appointments') {
      content = appointmentsPanel();
    } else if (_section == 'requests') {
      content = requestsPanel();
    } else if (width >= 1180) {
      content = Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
            child: Column(children: [
          patientsPanel(),
          const SizedBox(height: 16),
          requestsPanel(),
        ])),
        const SizedBox(width: 16),
        Expanded(
            child: Column(children: [
          appointmentsPanel(),
          const SizedBox(height: 16),
          monitoringPanel(),
        ])),
      ]);
    } else {
      content = Column(children: [
        patientsPanel(),
        const SizedBox(height: 16),
        appointmentsPanel(),
        const SizedBox(height: 16),
        requestsPanel(),
        const SizedBox(height: 16),
        monitoringPanel(),
      ]);
    }

    final main = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          const IconBadge(icon: Icons.dashboard, color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Doctor Dashboard',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
                Text('${doctor?.name ?? ''} - ${dep?.name ?? ''}',
                    style: const TextStyle(color: AppColors.muted)),
              ],
            ),
          ),
        ]),
        const SizedBox(height: 18),
        stats,
        const SizedBox(height: 18),
        content,
      ],
    );

    if (!wide) {
      return PageBody(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final sec in _sections)
              ChoiceChip(
                label: Text(sec.$2),
                selected: _section == sec.$1,
                onSelected: (_) => setState(() => _section = sec.$1),
              ),
          ]),
          const SizedBox(height: 16),
          main,
        ]),
      );
    }

    return PageBody(
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _sidebar(requests.length),
        const SizedBox(width: 20),
        Expanded(child: main),
      ]),
    );
  }

  Widget _sidebar(int pending) {
    Widget item(IconData icon, String label, bool active, VoidCallback onTap,
        {int badge = 0}) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Material(
          color: active ? Colors.white.withAlpha(36) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              child: Row(children: [
                Icon(icon, color: Colors.white, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(label,
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w600)),
                ),
                if (badge > 0)
                  CircleAvatar(
                    radius: 10,
                    backgroundColor: AppColors.orange,
                    child: Text('$badge',
                        style: const TextStyle(
                            fontSize: 11, color: Colors.white)),
                  ),
              ]),
            ),
          ),
        ),
      );
    }

    return Container(
      width: 230,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primaryDark,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(children: [
        for (final sec in _sections)
          item(sec.$3, sec.$2, _section == sec.$1,
              () => setState(() => _section = sec.$1),
              badge: sec.$1 == 'requests' ? pending : 0),
        item(Icons.monitor_heart_outlined, 'Monitoring', false,
            () => Navigator.pushReplacementNamed(context, '/monitoring')),
        item(Icons.sync, 'FHIR Sync', false,
            () => Navigator.pushReplacementNamed(context, '/sync')),
        const SizedBox(height: 40),
        item(Icons.logout, 'Logout', false, () {
          appState.logout();
          Navigator.pushNamedAndRemoveUntil(context, '/', (_) => false);
        }),
      ]),
    );
  }

  Widget _patientRow(Patient p) {
    final v = Db.latestVital(p.id);
    final level = v == null ? null : assess(v);
    return InkWell(
      onTap: () => Navigator.pushReplacementNamed(context, '/monitoring',
          arguments: p.id),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(children: [
          SizedBox(width: 48, child: Text(p.id)),
          Expanded(
              child: Text(p.fullName, overflow: TextOverflow.ellipsis)),
          SizedBox(width: 40, child: Text('${p.age}')),
          SizedBox(
            width: 96,
            child: Align(
              alignment: Alignment.centerLeft,
              child: StatusChip(
                  label: statusLabel(level), color: levelColor(level)),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _appointmentRow(Appointment a) {
    final p = Db.patientById(a.patientId);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(children: [
        SizedBox(
          width: 92,
          child: Text(
              a.date == ymd(DateTime.now()) ? a.time : '${a.date}\n${a.time}',
              style: const TextStyle(fontSize: 12)),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(p?.fullName ?? a.patientId,
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              Text(a.reason,
                  style:
                      const TextStyle(color: AppColors.muted, fontSize: 12)),
            ],
          ),
        ),
        StatusChip(label: a.status, color: appointmentColor(a.status)),
      ]),
    );
  }

  Widget _requestRow(Appointment a) {
    final p = Db.patientById(a.patientId);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${p?.fullName ?? a.patientId} (${a.patientId})',
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              Text('${a.reason} - ${a.date} ${a.time}',
                  style:
                      const TextStyle(color: AppColors.muted, fontSize: 12)),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Confirm',
          icon: const Icon(Icons.check_circle, color: AppColors.green),
          onPressed: () async {
            await Db.updateAppointmentStatus(a.id, kConfirmed);
            if (mounted) setState(() {});
          },
        ),
        IconButton(
          tooltip: 'Decline',
          icon: const Icon(Icons.cancel, color: AppColors.red),
          onPressed: () async {
            await Db.updateAppointmentStatus(a.id, kCancelled);
            if (mounted) setState(() {});
          },
        ),
      ]),
    );
  }
}

class _Stat extends StatelessWidget {
  final IconData icon;
  final String value, label;
  final Color color;
  const _Stat(this.icon, this.value, this.label, this.color);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 200,
      child: AppCard(
        padding: const EdgeInsets.all(14),
        child: Row(children: [
          IconBadge(icon: icon, color: color, size: 44),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value,
                    style: const TextStyle(
                        fontSize: 22, fontWeight: FontWeight.w900)),
                Text(label,
                    style: const TextStyle(
                        color: AppColors.muted, fontSize: 12)),
              ],
            ),
          ),
        ]),
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  final String title;
  final Widget child;
  final Widget? trailing;
  const _Panel({required this.title, required this.child, this.trailing});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SectionTitle(title, trailing: trailing),
          const SizedBox(height: 8),
          child,
        ]),
      ),
    );
  }
}

class _HeaderRow extends StatelessWidget {
  final List<String> labels;
  const _HeaderRow(this.labels);

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(
        color: AppColors.muted, fontSize: 12, fontWeight: FontWeight.w700);
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(children: [
        SizedBox(width: 48, child: Text(labels[0], style: style)),
        Expanded(child: Text(labels[1], style: style)),
        SizedBox(width: 40, child: Text(labels[2], style: style)),
        SizedBox(width: 96, child: Text(labels[3], style: style)),
      ]),
    );
  }
}

class _Empty extends StatelessWidget {
  final String text;
  const _Empty(this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Text(text, style: const TextStyle(color: AppColors.muted)),
      );
}

class _Mini extends StatelessWidget {
  final String label, value;
  final Color color;
  const _Mini(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 120,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withAlpha(24),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label,
            style: const TextStyle(color: AppColors.muted, fontSize: 12)),
        Text(value,
            style: TextStyle(
                color: color, fontWeight: FontWeight.w800, fontSize: 16)),
      ]),
    );
  }
}
