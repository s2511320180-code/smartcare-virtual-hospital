import 'package:flutter/material.dart';
import '../db.dart';
import '../theme.dart';
import '../widgets/common.dart';

class DepartmentsScreen extends StatelessWidget {
  const DepartmentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final depts = Db.departments();
    return PageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(children: [
            IconBadge(icon: Icons.local_hospital, color: AppColors.primary),
            SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Medical Departments',
                      style:
                          TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
                  Text(
                      'Explore our specialized departments and access virtual healthcare services.',
                      style: TextStyle(color: AppColors.muted)),
                ],
              ),
            ),
          ]),
          const SizedBox(height: 22),
          LayoutBuilder(builder: (context, c) {
            final cols = c.maxWidth >= 900 ? 3 : (c.maxWidth >= 560 ? 2 : 1);
            const gap = 16.0;
            final w = (c.maxWidth - gap * (cols - 1)) / cols;
            return Wrap(spacing: gap, runSpacing: gap, children: [
              for (final d in depts)
                SizedBox(
                  width: w,
                  child: AppCard(
                    onTap: () => Navigator.pushReplacementNamed(
                        context, '/booking',
                        arguments: d.id),
                    child: Row(children: [
                      IconBadge(
                          icon: deptIcon(d.id), color: deptColor(d.id), size: 58),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(d.name,
                                style: const TextStyle(
                                    fontSize: 18, fontWeight: FontWeight.w800)),
                            const SizedBox(height: 4),
                            Text(d.description,
                                style: const TextStyle(
                                    color: AppColors.muted, fontSize: 13)),
                            const SizedBox(height: 6),
                            Text('${Db.doctorsByDept(d.id).length} doctor(s)',
                                style: const TextStyle(
                                    color: AppColors.primary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ),
                      const Icon(Icons.arrow_forward_ios,
                          size: 16, color: AppColors.primary),
                    ]),
                  ),
                ),
            ]);
          }),
        ],
      ),
    );
  }
}
