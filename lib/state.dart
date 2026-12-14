import 'package:flutter/foundation.dart';

class Session {
  final String role; // 'patient' | 'doctor'
  final String id;
  final String name;
  const Session(this.role, this.id, this.name);
  bool get isDoctor => role == 'doctor';
  bool get isPatient => role == 'patient';
}

class AppState extends ChangeNotifier {
  Session? session;

  void login(Session s) {
    session = s;
    notifyListeners();
  }

  void logout() {
    session = null;
    notifyListeners();
  }
}

final appState = AppState();
