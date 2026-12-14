import 'package:flutter/material.dart';
import '../db.dart';
import '../fhir.dart';
import '../state.dart';
import '../theme.dart';
import '../utils.dart';
import '../widgets/common.dart';

class SyncScreen extends StatefulWidget {
  const SyncScreen({super.key});

  @override
  State<SyncScreen> createState() => _SyncScreenState();
}

class _SyncScreenState extends State<SyncScreen> {
  late final TextEditingController _url =
      TextEditingController(text: Db.syncBase);
  bool _busy = false;
  String? _message;
  bool _isError = false;

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  Future<void> _toggle(bool on) async {
    if (on) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Enable FHIR sync?'),
          content: const Text(
              'hapi.fhir.org is a PUBLIC test server: anything you send is visible to everyone and may be deleted at any time.\n\n'
              'Use fictional patients only. Phone, email, address, national ID and passwords are never sent.'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel')),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('I understand, enable')),
          ],
        ),
      );
      if (ok != true) return;
    }
    await Db.setSyncEnabled(on);
    if (mounted) setState(() {});
  }

  Future<void> _run(Future<String> Function() job) async {
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final m = await job();
      _message = m;
      _isError = false;
    } on FhirException catch (e) {
      _message = e.message;
      _isError = true;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveUrl() async {
    final v = _url.text.trim();
    if (!v.startsWith('http')) {
      showMsg(context, 'Enter a valid http(s) URL.', error: true);
      return;
    }
    await Db.setSyncBase(v);
    if (mounted) showMsg(context, 'Server URL saved.');
  }

  @override
  Widget build(BuildContext context) {
    final s = appState.session;
    if (s == null || !s.isDoctor) {
      return const LockedPage(
          message: 'FHIR synchronization is available to doctor accounts only.');
    }
    final pend = FhirSync.pending();
    final last = Db.lastSync;
    final enabled = Db.syncEnabled;
    final ids = Db.syncedIds();

    return PageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('FHIR Synchronization',
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
          const Text(
              'Local database (Hive) is the main store. Sync pushes a copy to a FHIR R4 server.',
              style: TextStyle(color: AppColors.muted)),
          const SizedBox(height: 16),
          const AppCard(
            color: Color(0xFFFFF4E0),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Icons.privacy_tip_outlined, color: AppColors.orange),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Privacy: the default server is public. Sync fictional data only. '
                  'Only name, gender, birth date, appointments and vital-sign readings are sent.',
                ),
              ),
            ]),
          ),
          const SizedBox(height: 16),
          AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Switch(value: enabled, onChanged: _busy ? null : _toggle),
                const Expanded(
                    child: Text('Enable sync with FHIR server',
                        style: TextStyle(fontWeight: FontWeight.w700))),
              ]),
              const SizedBox(height: 10),
              TextField(
                controller: _url,
                decoration: fieldDeco('FHIR base URL', icon: Icons.cloud_outlined),
              ),
              const SizedBox(height: 10),
              Wrap(spacing: 10, runSpacing: 10, children: [
                OutlinedButton(
                    style: outlinedStyle(),
                    onPressed: _busy ? null : _saveUrl,
                    child: const Text('Save URL')),
                OutlinedButton.icon(
                  style: outlinedStyle(),
                  onPressed: _busy
                      ? null
                      : () => _run(() async {
                            await Db.setSyncBase(_url.text.trim());
                            return FhirSync.testConnection();
                          }),
                  icon: const Icon(Icons.wifi_tethering),
                  label: const Text('Test connection'),
                ),
              ]),
            ]),
          ),
          const SizedBox(height: 16),
          AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const SectionTitle('Waiting to be synced'),
              const SizedBox(height: 10),
              Wrap(spacing: 10, runSpacing: 8, children: [
                StatusChip(
                    label: 'Patients: ${pend.patients}',
                    color: AppColors.primary),
                StatusChip(
                    label: 'Practitioners: ${pend.practitioners}',
                    color: AppColors.primary),
                StatusChip(
                    label: 'Appointments: ${pend.appointments}',
                    color: AppColors.orange),
                StatusChip(
                    label: 'Readings: ${pend.vitals}', color: AppColors.green),
              ]),
              const SizedBox(height: 8),
              Text(
                last == null
                    ? 'Never synced.'
                    : 'Last sync: ${fmtDate(last)} ${fmtTime(last)}',
                style: const TextStyle(color: AppColors.muted, fontSize: 12),
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                style: filledStyle(),
                onPressed: (!enabled || _busy)
                    ? null
                    : () => _run(() async {
                          final r = await FhirSync.syncNow();
                          return r.total == 0
                              ? 'Everything is already up to date.'
                              : 'Synced ${r.patients} patient(s), ${r.practitioners} practitioner(s), '
                                  '${r.appointments} appointment(s), ${r.observations} observation(s).';
                        }),
                icon: _busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.sync),
                label: Text(_busy ? 'Working...' : 'Sync now'),
              ),
              if (!enabled)
                const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: Text('Turn the switch on first.',
                      style: TextStyle(color: AppColors.muted, fontSize: 12)),
                ),
              if (_message != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(_message!,
                      style: TextStyle(
                          color: _isError ? AppColors.red : AppColors.green,
                          fontWeight: FontWeight.w600)),
                ),
            ]),
          ),
          const SizedBox(height: 16),
          AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const SectionTitle('Resources on the server'),
              const SizedBox(height: 8),
              if (ids.isEmpty)
                const Text('Nothing synced yet.',
                    style: TextStyle(color: AppColors.muted))
              else
                for (final e in ids)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: SelectableText(
                      '${e.key.replaceFirst(':', ' ')}  ->  ${Db.syncBase}/${e.key.split(':').first}/${e.value}',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
            ]),
          ),
        ],
      ),
    );
  }
}
