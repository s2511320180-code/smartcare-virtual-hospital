import 'package:flutter/material.dart';
import '../state.dart';
import '../theme.dart';
import 'common.dart';

class _NavItem {
  final String label, route;
  const _NavItem(this.label, this.route);
}

class AppShell extends StatelessWidget {
  final String route;
  final Widget child;
  const AppShell({super.key, required this.route, required this.child});

  List<_NavItem> _items(Session? s) => [
        const _NavItem('Home', '/'),
        const _NavItem('Departments', '/departments'),
        const _NavItem('Appointments', '/booking'),
        if (s != null && s.isDoctor) ...const [
          _NavItem('Dashboard', '/doctor'),
          _NavItem('Monitoring', '/monitoring'),
          _NavItem('FHIR Sync', '/sync'),
        ],
        if (s != null && s.isPatient) const _NavItem('My Health', '/monitoring'),
      ];

  void _go(BuildContext context, String r) {
    if (r == route) return;
    Navigator.of(context).pushReplacementNamed(r);
  }

  void _logout(BuildContext context) {
    appState.logout();
    Navigator.of(context).pushNamedAndRemoveUntil('/', (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final s = appState.session;
        final items = _items(s);
        return LayoutBuilder(builder: (context, c) {
          final wide = c.maxWidth >= 920;
          return Scaffold(
            backgroundColor: AppColors.bg,
            appBar: wide
                ? null
                : AppBar(
                    backgroundColor: Colors.white,
                    surfaceTintColor: Colors.white,
                    title: const AppLogo(),
                  ),
            drawer: wide ? null : _drawer(context, items, s),
            body: Column(children: [
              if (wide) _topBar(context, items, s),
              Expanded(child: child),
            ]),
          );
        });
      },
    );
  }

  Widget _topBar(BuildContext context, List<_NavItem> items, Session? s) {
    return Container(
      height: 68,
      padding: const EdgeInsets.symmetric(horizontal: 28),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(children: [
        const AppLogo(),
        const SizedBox(width: 40),
        for (final it in items)
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: TextButton(
              onPressed: () => _go(context, it.route),
              child: Text(
                it.label,
                style: TextStyle(
                  fontWeight:
                      it.route == route ? FontWeight.w800 : FontWeight.w500,
                  color: it.route == route
                      ? AppColors.primary
                      : AppColors.text,
                ),
              ),
            ),
          ),
        const Spacer(),
        if (s == null) ...[
          OutlinedButton(
            style: outlinedStyle(),
            onPressed: () => _go(context, '/login'),
            child: const Text('Login'),
          ),
          const SizedBox(width: 10),
          FilledButton(
            style: filledStyle(),
            onPressed: () => _go(context, '/register'),
            child: const Text('Register'),
          ),
        ] else ...[
          const CircleAvatar(
            radius: 17,
            backgroundColor: AppColors.primary,
            child: Icon(Icons.person, color: Colors.white, size: 19),
          ),
          const SizedBox(width: 10),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.name,
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 14)),
              Text(s.isDoctor ? 'Doctor' : 'Patient',
                  style:
                      const TextStyle(fontSize: 11, color: AppColors.muted)),
            ],
          ),
          const SizedBox(width: 8),
          IconButton(
            tooltip: 'Logout',
            onPressed: () => _logout(context),
            icon: const Icon(Icons.logout),
          ),
        ],
      ]),
    );
  }

  Widget _drawer(BuildContext context, List<_NavItem> items, Session? s) {
    return Drawer(
      child: SafeArea(
        child: ListView(children: [
          const Padding(
            padding: EdgeInsets.all(18),
            child: AppLogo(),
          ),
          if (s != null)
            ListTile(
              leading: const Icon(Icons.person),
              title: Text(s.name),
              subtitle: Text(s.isDoctor ? 'Doctor' : 'Patient'),
            ),
          const Divider(),
          for (final it in items)
            ListTile(
              title: Text(it.label),
              selected: it.route == route,
              onTap: () => _go(context, it.route),
            ),
          const Divider(),
          if (s == null) ...[
            ListTile(
              leading: const Icon(Icons.login),
              title: const Text('Login'),
              onTap: () => _go(context, '/login'),
            ),
            ListTile(
              leading: const Icon(Icons.person_add_alt),
              title: const Text('Register'),
              onTap: () => _go(context, '/register'),
            ),
          ] else
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Logout'),
              onTap: () => _logout(context),
            ),
        ]),
      ),
    );
  }
}
