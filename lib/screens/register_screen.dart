import 'package:flutter/material.dart';
import '../db.dart';
import '../state.dart';
import '../theme.dart';
import '../utils.dart';
import '../widgets/common.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _nid = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _address = TextEditingController();
  final _pass = TextEditingController();
  DateTime? _dob;
  String _gender = 'Male';
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_name, _nid, _phone, _email, _address, _pass]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDob() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _dob ?? DateTime(2000),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );
    if (d != null) setState(() => _dob = d);
  }

  String? _req(String? v) => (v == null || v.trim().isEmpty) ? 'Required' : null;

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    if (_dob == null) {
      showMsg(context, 'Please select your date of birth.', error: true);
      return;
    }
    setState(() => _busy = true);
    try {
      final p = await Db.registerPatient(
        fullName: _name.text,
        nationalId: _nid.text,
        dob: ymd(_dob!),
        gender: _gender,
        phone: _phone.text,
        email: _email.text,
        address: _address.text,
        password: _pass.text,
      );
      appState.login(Session('patient', p.id, p.fullName));
      if (!mounted) return;
      showMsg(context, 'Account created. Your Patient ID is ${p.id}.');
      Navigator.pushReplacementNamed(context, '/booking');
    } on DbException catch (e) {
      if (mounted) showMsg(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final info = AppCard(
      color: const Color(0xFFEAF2FF),
      padding: const EdgeInsets.all(24),
      child: Column(children: const [
        IconBadge(
            icon: Icons.person_add_alt_1, color: AppColors.primary, size: 72),
        SizedBox(height: 14),
        Text('Create Your\nPatient Account',
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: AppColors.primaryDark)),
        SizedBox(height: 18),
        _Bullet(Icons.calendar_month, 'Book Appointments'),
        _Bullet(Icons.videocam, 'Virtual Consultation'),
        _Bullet(Icons.monitor_heart, 'Monitor Your Health'),
      ]),
    );

    final form = AppCard(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: _form,
        child: LayoutBuilder(builder: (context, c) {
          final cols = c.maxWidth >= 560;
          final w = cols ? (c.maxWidth - 16) / 2 : c.maxWidth;
          Widget f(Widget child) => SizedBox(width: w, child: child);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Patient Registration',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              const Text('Your Patient ID is generated automatically.',
                  style: TextStyle(color: AppColors.muted)),
              const SizedBox(height: 18),
              Wrap(spacing: 16, runSpacing: 14, children: [
                f(TextFormField(
                  controller: _name,
                  decoration: fieldDeco('Full Name *', icon: Icons.person_outline),
                  validator: _req,
                )),
                f(TextFormField(
                  controller: _nid,
                  decoration: fieldDeco('National ID *', icon: Icons.badge_outlined),
                  validator: _req,
                )),
                f(InkWell(
                  onTap: _pickDob,
                  child: InputDecorator(
                    decoration: fieldDeco('Date of Birth *',
                        icon: Icons.cake_outlined),
                    child: Text(_dob == null ? 'Select date' : fmtDate(_dob!)),
                  ),
                )),
                f(SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'Male', label: Text('Male')),
                    ButtonSegment(value: 'Female', label: Text('Female')),
                  ],
                  selected: {_gender},
                  onSelectionChanged: (s) => setState(() => _gender = s.first),
                )),
                f(TextFormField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  decoration: fieldDeco('Phone Number *', icon: Icons.phone_outlined),
                  validator: _req,
                )),
                f(TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: fieldDeco('Email Address *', icon: Icons.email_outlined),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Required';
                    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim())) {
                      return 'Enter a valid email';
                    }
                    return null;
                  },
                )),
                f(TextFormField(
                  controller: _address,
                  decoration: fieldDeco('Address', icon: Icons.home_outlined),
                )),
                f(TextFormField(
                  controller: _pass,
                  obscureText: true,
                  decoration: fieldDeco('Password * (min 4 characters)',
                      icon: Icons.lock_outline),
                  validator: (v) =>
                      (v == null || v.length < 4) ? 'At least 4 characters' : null,
                )),
              ]),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: filledStyle(),
                  onPressed: _busy ? null : _submit,
                  icon: const Icon(Icons.person_add),
                  label: const Text('Register'),
                ),
              ),
            ],
          );
        }),
      ),
    );

    return PageBody(
      child: LayoutBuilder(builder: (context, c) {
        if (c.maxWidth >= 900) {
          return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(width: 320, child: info),
            const SizedBox(width: 20),
            Expanded(child: form),
          ]);
        }
        return form;
      }),
    );
  }
}

class _Bullet extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Bullet(this.icon, this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          Icon(icon, color: AppColors.primary, size: 20),
          const SizedBox(width: 10),
          Text(text, style: const TextStyle(fontWeight: FontWeight.w600)),
        ]),
      );
}
