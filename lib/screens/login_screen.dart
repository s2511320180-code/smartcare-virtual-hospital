import 'package:flutter/material.dart';
import '../db.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/common.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  bool _hide = true;

  @override
  void dispose() {
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_form.currentState!.validate()) return;
    final s = Db.authenticate(_email.text, _pass.text);
    if (s == null) {
      showMsg(context, 'Incorrect email or password.', error: true);
      return;
    }
    appState.login(s);
    Navigator.pushReplacementNamed(context, s.isDoctor ? '/doctor' : '/');
  }

  @override
  Widget build(BuildContext context) {
    return PageBody(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Column(children: [
            AppCard(
              padding: const EdgeInsets.all(26),
              child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Login',
                        style: TextStyle(
                            fontSize: 24, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 18),
                    TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      decoration:
                          fieldDeco('Email Address', icon: Icons.email_outlined),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Required' : null,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _pass,
                      obscureText: _hide,
                      decoration:
                          fieldDeco('Password', icon: Icons.lock_outline)
                              .copyWith(
                        suffixIcon: IconButton(
                          icon: Icon(_hide
                              ? Icons.visibility_off
                              : Icons.visibility),
                          onPressed: () => setState(() => _hide = !_hide),
                        ),
                      ),
                      validator: (v) =>
                          (v == null || v.isEmpty) ? 'Required' : null,
                      onFieldSubmitted: (_) => _submit(),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        style: filledStyle(),
                        onPressed: _submit,
                        child: const Text('Login'),
                      ),
                    ),
                    Center(
                      child: TextButton(
                        onPressed: () => Navigator.pushReplacementNamed(
                            context, '/register'),
                        child: const Text('New patient? Create an account'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            const AppCard(
              color: Color(0xFFEAF2FF),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Demo accounts (password: 1234)',
                      style: TextStyle(fontWeight: FontWeight.w800)),
                  SizedBox(height: 6),
                  Text('Doctor: dr.ahmed@smartcare.demo'),
                  Text('Patient: ali@smartcare.demo'),
                ],
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
