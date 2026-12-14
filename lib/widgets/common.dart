import 'package:flutter/material.dart';
import '../health.dart';
import '../theme.dart';

const _deptIcons = <String, IconData>{
  'DEP1': Icons.favorite,
  'DEP2': Icons.air,
  'DEP3': Icons.psychology,
  'DEP4': Icons.child_care,
  'DEP5': Icons.healing,
  'DEP6': Icons.accessibility_new,
};
IconData deptIcon(String id) => _deptIcons[id] ?? Icons.local_hospital;

const _deptColors = [
  Color(0xFFE5484D),
  Color(0xFF1E88E5),
  Color(0xFF7C4DFF),
  Color(0xFF00A3BF),
  Color(0xFF2EAD6B),
  Color(0xFFF59E0B),
];
Color deptColor(String id) {
  final n = int.tryParse(id.replaceAll(RegExp(r'\D'), '')) ?? 1;
  return _deptColors[(n - 1) % _deptColors.length];
}

Color levelColor(VitalLevel? l) {
  switch (l) {
    case VitalLevel.normal:
      return AppColors.green;
    case VitalLevel.warning:
      return AppColors.orange;
    case VitalLevel.critical:
      return AppColors.red;
    case null:
      return AppColors.muted;
  }
}

Color appointmentColor(String status) {
  switch (status) {
    case 'Confirmed':
      return AppColors.green;
    case 'Pending':
      return AppColors.orange;
    case 'Cancelled':
      return AppColors.red;
    default:
      return AppColors.primary;
  }
}

void showMsg(BuildContext context, String text, {bool error = false}) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    content: Text(text),
    backgroundColor: error ? AppColors.red : AppColors.primaryDark,
    behavior: SnackBarBehavior.floating,
  ));
}

class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color color;
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.onTap,
    this.color = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(16);
    return Container(
      decoration: BoxDecoration(
        color: color,
        borderRadius: r,
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withAlpha(16),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: r,
        child: InkWell(
          borderRadius: r,
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

class PageBody extends StatelessWidget {
  final Widget child;
  const PageBody({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Padding(padding: const EdgeInsets.all(20), child: child),
        ),
      ),
    );
  }
}

class IconBadge extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;
  const IconBadge(
      {super.key, required this.icon, required this.color, this.size = 48});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withAlpha(30),
        borderRadius: BorderRadius.circular(size / 3),
      ),
      child: Icon(icon, color: color, size: size * 0.52),
    );
  }
}

class StatusChip extends StatelessWidget {
  final String label;
  final Color color;
  const StatusChip({super.key, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withAlpha(30),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(label,
          style: TextStyle(
              color: color, fontSize: 12, fontWeight: FontWeight.w700)),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const SectionTitle(this.text, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Expanded(
        child: Text(text,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
      ),
      if (trailing != null) trailing!,
    ]);
  }
}

class AppLogo extends StatelessWidget {
  const AppLogo({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(11),
        ),
        child: const Icon(Icons.monitor_heart, color: Colors.white, size: 22),
      ),
      const SizedBox(width: 10),
      const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('SmartCare',
              style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryDark,
                  height: 1.1)),
          Text('Virtual Hospital',
              style: TextStyle(fontSize: 11, color: AppColors.muted)),
        ],
      ),
    ]);
  }
}

class LockedPage extends StatelessWidget {
  final String message;
  final bool showLogin;
  const LockedPage({super.key, required this.message, this.showLogin = true});

  @override
  Widget build(BuildContext context) {
    return PageBody(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: AppCard(
            padding: const EdgeInsets.all(28),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const IconBadge(icon: Icons.lock_outline, color: AppColors.primary, size: 64),
              const SizedBox(height: 16),
              Text(message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 16)),
              if (showLogin) ...[
                const SizedBox(height: 20),
                FilledButton(
                  style: filledStyle(),
                  onPressed: () =>
                      Navigator.pushReplacementNamed(context, '/login'),
                  child: const Text('Login'),
                ),
                TextButton(
                  onPressed: () =>
                      Navigator.pushReplacementNamed(context, '/register'),
                  child: const Text('Create a patient account'),
                ),
              ],
            ]),
          ),
        ),
      ),
    );
  }
}
