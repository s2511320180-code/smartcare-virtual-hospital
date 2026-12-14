import 'package:flutter/material.dart';
import '../db.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/common.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static const _services = <(String, IconData, String?)>[
    ('Virtual Consultation', Icons.videocam, '/booking'),
    ('Patient Monitoring', Icons.monitor_heart, '/monitoring'),
    ('Medical Records', Icons.folder_shared, null),
    ('E-Prescription', Icons.medication, null),
    ('Laboratory Results', Icons.science, null),
  ];

  Future<void> _reset(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset demo data?'),
        content: const Text(
            'All locally stored accounts, appointments and readings will be deleted and the demo data restored.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Reset')),
        ],
      ),
    );
    if (ok != true) return;
    await Db.resetDemoData();
    appState.logout();
    if (!context.mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, '/', (_) => false);
    showMsg(context, 'Demo data restored.');
  }

  @override
  Widget build(BuildContext context) {
    final depts = Db.departments();
    return PageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _Hero(),
          const SizedBox(height: 28),
          SectionTitle(
            'Medical Departments',
            trailing: TextButton(
              onPressed: () =>
                  Navigator.pushReplacementNamed(context, '/departments'),
              child: const Text('View All'),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(spacing: 14, runSpacing: 14, children: [
            for (final d in depts.take(5))
              SizedBox(
                width: 160,
                child: AppCard(
                  onTap: () => Navigator.pushReplacementNamed(
                      context, '/booking',
                      arguments: d.id),
                  child: Column(children: [
                    IconBadge(icon: deptIcon(d.id), color: deptColor(d.id)),
                    const SizedBox(height: 10),
                    Text(d.name,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                  ]),
                ),
              ),
          ]),
          const SizedBox(height: 28),
          const SectionTitle('Our Services'),
          const SizedBox(height: 10),
          Wrap(spacing: 14, runSpacing: 14, children: [
            for (final sv in _services)
              SizedBox(
                width: 180,
                child: AppCard(
                  onTap: () {
                    if (sv.$3 == null) {
                      showMsg(context,
                          '${sv.$1} is not part of this prototype yet.');
                    } else {
                      Navigator.pushReplacementNamed(context, sv.$3!);
                    }
                  },
                  child: Column(children: [
                    IconBadge(icon: sv.$2, color: AppColors.primary),
                    const SizedBox(height: 10),
                    Text(sv.$1,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                  ]),
                ),
              ),
          ]),
          const SizedBox(height: 32),
          Center(
            child: Column(children: [
              const Text(
                'Educational prototype - all patient data is fictional and stored locally on this device.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.muted, fontSize: 12),
              ),
              TextButton(
                onPressed: () => _reset(context),
                child: const Text('Reset demo data'),
              ),
            ]),
          ),
        ],
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero();

  @override
  Widget build(BuildContext context) {
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('SmartCare\nVirtual Hospital',
            style: TextStyle(
                fontSize: 40,
                height: 1.1,
                fontWeight: FontWeight.w900,
                color: AppColors.primaryDark)),
        const SizedBox(height: 12),
        const Text('Digital Healthcare, Anytime, Anywhere',
            style: TextStyle(fontSize: 17, color: AppColors.muted)),
        const SizedBox(height: 22),
        FilledButton.icon(
          style: filledStyle(),
          onPressed: () =>
              Navigator.pushReplacementNamed(context, '/booking'),
          icon: const Icon(Icons.calendar_month),
          label: const Text('Book Appointment'),
        ),
      ],
    );
    final visual = SizedBox(
      height: 220,
      child: Stack(alignment: Alignment.center, children: [
        Container(
          width: 190,
          height: 190,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              colors: [Color(0xFFBFD6FF), Color(0xFFE8F0FF)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            border: Border.all(color: Colors.white, width: 6),
          ),
          child: const Icon(Icons.monitor_heart,
              size: 96, color: AppColors.primary),
        ),
        const Positioned(
            left: 30,
            top: 20,
            child: IconBadge(
                icon: Icons.videocam, color: AppColors.primary, size: 52)),
        const Positioned(
            right: 30,
            top: 40,
            child: IconBadge(
                icon: Icons.favorite, color: AppColors.red, size: 52)),
        const Positioned(
            right: 50,
            bottom: 10,
            child: IconBadge(
                icon: Icons.calendar_month, color: AppColors.green, size: 52)),
      ]),
    );
    return AppCard(
      padding: const EdgeInsets.all(28),
      child: LayoutBuilder(builder: (context, c) {
        if (c.maxWidth > 700) {
          return Row(children: [
            Expanded(child: text),
            const SizedBox(width: 24),
            Expanded(child: visual),
          ]);
        }
        return Column(children: [text, const SizedBox(height: 20), visual]);
      }),
    );
  }
}
