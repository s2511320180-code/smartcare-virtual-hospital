import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'models.dart';
import 'state.dart';
import 'utils.dart';

class DbException implements Exception {
  final String message;
  DbException(this.message);
  @override
  String toString() => message;
}

/// Local database (Hive). Works on Android, iOS, Web and Desktop.
class Db {
  Db._();

  static late Box _deps, _docs, _pats, _apps, _vits, _meta, _sync;

  static Future<void> init() async {
    await Hive.initFlutter();
    _deps = await Hive.openBox('departments');
    _docs = await Hive.openBox('doctors');
    _pats = await Hive.openBox('patients');
    _apps = await Hive.openBox('appointments');
    _vits = await Hive.openBox('vitals');
    _meta = await Hive.openBox('meta');
    _sync = await Hive.openBox('fhir_sync');
    if (_meta.get('seeded') != true) {
      await _seed();
      await _meta.put('seeded', true);
    }
  }

  // ---------------------------------------------------------------- helpers
  static List<Map<String, dynamic>> _all(Box b) =>
      b.values.map((e) => Map<String, dynamic>.from(e as Map)).toList();

  static Future<String> _nextId(String prefix, int pad) async {
    final n = ((_meta.get('seq_$prefix') ?? 0) as int) + 1;
    await _meta.put('seq_$prefix', n);
    return '$prefix${n.toString().padLeft(pad, '0')}';
  }

  /// Educational hashing only. A real system needs bcrypt/argon2 on a server.
  static String hashPassword(String id, String password) =>
      sha256.convert(utf8.encode('smartcare:$id:$password')).toString();

  // ------------------------------------------------------------ departments
  static List<Department> departments() =>
      _all(_deps).map(Department.fromMap).toList();

  static Department? departmentById(String id) {
    for (final d in departments()) {
      if (d.id == id) return d;
    }
    return null;
  }

  // ---------------------------------------------------------------- doctors
  static List<Doctor> doctors() => _all(_docs).map(Doctor.fromMap).toList();

  static List<Doctor> doctorsByDept(String depId) =>
      doctors().where((d) => d.departmentId == depId).toList();

  static Doctor? doctorById(String id) {
    for (final d in doctors()) {
      if (d.id == id) return d;
    }
    return null;
  }

  static Future<String> _addDoctor(
      String name, String depId, String email) async {
    final id = await _nextId('D', 3);
    final d = Doctor(
      id: id,
      name: name,
      departmentId: depId,
      email: email.toLowerCase(),
      passHash: hashPassword(id, '1234'),
    );
    await _docs.put(id, d.toMap());
    return id;
  }

  // --------------------------------------------------------------- patients
  static List<Patient> patients() => _all(_pats).map(Patient.fromMap).toList();

  static Patient? patientById(String id) {
    for (final p in patients()) {
      if (p.id == id) return p;
    }
    return null;
  }

  static bool _emailTaken(String email) =>
      doctors().any((d) => d.email == email) ||
      patients().any((p) => p.email == email);

  static Future<Patient> registerPatient({
    required String fullName,
    required String nationalId,
    required String dob,
    required String gender,
    required String phone,
    required String email,
    required String address,
    required String password,
  }) async {
    final e = email.trim().toLowerCase();
    if (_emailTaken(e)) {
      throw DbException('This email is already registered.');
    }
    if (patients().any((p) => p.nationalId == nationalId.trim())) {
      throw DbException('This National ID is already registered.');
    }
    final id = await _nextId('P', 3);
    final p = Patient(
      id: id,
      fullName: fullName.trim(),
      nationalId: nationalId.trim(),
      dob: dob,
      gender: gender,
      phone: phone.trim(),
      email: e,
      address: address.trim(),
      passHash: hashPassword(id, password),
    );
    await _pats.put(id, p.toMap());
    return p;
  }

  // ------------------------------------------------------------------- auth
  static Session? authenticate(String email, String password) {
    final e = email.trim().toLowerCase();
    for (final d in doctors()) {
      if (d.email == e && d.passHash == hashPassword(d.id, password)) {
        return Session('doctor', d.id, d.name);
      }
    }
    for (final p in patients()) {
      if (p.email == e && p.passHash == hashPassword(p.id, password)) {
        return Session('patient', p.id, p.fullName);
      }
    }
    return null;
  }

  // ----------------------------------------------------------- appointments
  static List<Appointment> appointments({String? patientId, String? doctorId}) {
    final list = _all(_apps)
        .map(Appointment.fromMap)
        .where((a) =>
            (patientId == null || a.patientId == patientId) &&
            (doctorId == null || a.doctorId == doctorId))
        .toList();
    list.sort((a, b) => a.when.compareTo(b.when));
    return list;
  }

  static Set<String> bookedSlots(String doctorId, String date) => appointments(
        doctorId: doctorId,
      )
          .where((a) => a.date == date && a.status != kCancelled)
          .map((a) => a.time)
          .toSet();

  static Future<Appointment> addAppointment({
    required String patientId,
    required String doctorId,
    required String departmentId,
    required String date,
    required String time,
    String reason = '',
    String status = kPending,
  }) async {
    if (bookedSlots(doctorId, date).contains(time)) {
      throw DbException('This time slot is already booked. Choose another.');
    }
    final id = await _nextId('A', 4);
    final a = Appointment(
      id: id,
      patientId: patientId,
      doctorId: doctorId,
      departmentId: departmentId,
      date: date,
      time: time,
      status: status,
      reason: reason.isEmpty ? 'Consultation' : reason,
    );
    await _apps.put(id, a.toMap());
    return a;
  }

  static Future<void> updateAppointmentStatus(String id, String status) async {
    final raw = _apps.get(id);
    if (raw == null) return;
    final m = Map<String, dynamic>.from(raw as Map);
    m['status'] = status;
    await _apps.put(id, m);
  }

  // ----------------------------------------------------------------- vitals
  static List<Vital> vitalsFor(String patientId, {int limit = 12}) {
    final list = _all(_vits)
        .map(Vital.fromMap)
        .where((v) => v.patientId == patientId)
        .toList();
    list.sort((a, b) => a.at.compareTo(b.at));
    if (list.length > limit) return list.sublist(list.length - limit);
    return list;
  }

  static Vital? latestVital(String patientId) {
    final l = vitalsFor(patientId, limit: 1);
    return l.isEmpty ? null : l.last;
  }

  static Future<void> addVital(Vital v) async {
    final id = await _nextId('V', 6);
    await _vits.put(id, {...v.toMap(), 'id': id});
    // keep at most 100 readings per patient
    final mine = _all(_vits)
        .map(Vital.fromMap)
        .where((x) => x.patientId == v.patientId)
        .toList()
      ..sort((a, b) => a.at.compareTo(b.at));
    if (mine.length > 100) {
      for (final old in mine.take(mine.length - 100)) {
        await _vits.delete(old.id);
      }
    }
  }

  // ------------------------------------------------------------- FHIR sync
  static const defaultFhirBase = 'https://hapi.fhir.org/baseR4';

  static String get syncBase =>
      (_sync.get('base') as String?) ?? defaultFhirBase;
  static Future<void> setSyncBase(String v) => _sync.put('base', v);

  static bool get syncEnabled => _sync.get('enabled') == true;
  static Future<void> setSyncEnabled(bool v) => _sync.put('enabled', v);

  /// Random per-install namespace so identifiers never collide with other
  /// people using the same public FHIR server.
  static Future<String> installId() async {
    var id = _sync.get('install') as String?;
    if (id == null) {
      final r = Random.secure();
      id = List.generate(12, (_) => r.nextInt(16).toRadixString(16)).join();
      await _sync.put('install', id);
    }
    return id;
  }

  static DateTime? get lastSync {
    final v = _sync.get('last') as String?;
    return v == null ? null : DateTime.tryParse(v);
  }

  static Future<void> setLastSync(DateTime t) =>
      _sync.put('last', t.toIso8601String());

  /// key examples: 'Patient:P001', 'Practitioner:D001', 'Appointment:A0001'
  static String? fhirId(String key) => _sync.get('id:$key') as String?;
  static Future<void> setFhirId(String key, String id) =>
      _sync.put('id:$key', id);

  static String? syncedStatus(String apptId) =>
      _sync.get('st:$apptId') as String?;
  static Future<void> setSyncedStatus(String apptId, String status) =>
      _sync.put('st:$apptId', status);

  static bool vitalSynced(String vitalId) => _sync.get('v:$vitalId') == true;
  static Future<void> setVitalSynced(String vitalId) =>
      _sync.put('v:$vitalId', true);

  static List<MapEntry<String, String>> syncedIds() => [
        for (final k in _sync.keys)
          if (k is String &&
              (k.startsWith('id:Patient:') || k.startsWith('id:Practitioner:')))
            MapEntry(k.substring(3), _sync.get(k) as String),
      ];

  /// All stored readings of a patient that were not yet sent to FHIR.
  static List<Vital> unsyncedVitals(String patientId) =>
      vitalsFor(patientId, limit: 100)
          .where((v) => !vitalSynced(v.id))
          .toList();

  // ------------------------------------------------------------------- seed
  static Future<void> resetDemoData() async {
    for (final b in [_deps, _docs, _pats, _apps, _vits, _meta, _sync]) {
      await b.clear();
    }
    await _seed();
    await _meta.put('seeded', true);
  }

  static Future<void> _seedVitals(
    String pid, {
    required int hr,
    required int sys,
    required int dia,
    required int spo2,
    required double temp,
    required int glucose,
  }) async {
    final r = Random(pid.hashCode);
    final now = DateTime.now();
    for (var i = 7; i >= 0; i--) {
      final id = await _nextId('V', 6);
      final v = Vital(
        id: id,
        patientId: pid,
        at: now.subtract(Duration(minutes: i * 10)),
        hr: hr + r.nextInt(7) - 3,
        sys: sys + r.nextInt(7) - 3,
        dia: dia + r.nextInt(5) - 2,
        spo2: (spo2 + r.nextInt(3) - 1).clamp(70, 100).toInt(),
        temp: double.parse((temp + (r.nextInt(5) - 2) / 10).toStringAsFixed(1)),
        glucose: glucose + r.nextInt(9) - 4,
      );
      await _vits.put(id, v.toMap());
    }
  }

  static Future<void> _seed() async {
    const deps = [
      [
        'DEP1',
        'Cardiology',
        'Diagnosis and treatment of heart and blood vessel diseases.'
      ],
      ['DEP2', 'Pulmonology', 'Care for respiratory and lung conditions.'],
      [
        'DEP3',
        'Neurology',
        'Diagnosis and management of brain, nerve, and spine conditions.'
      ],
      [
        'DEP4',
        'Pediatrics',
        'Comprehensive healthcare for infants, children, and adolescents.'
      ],
      [
        'DEP5',
        'Gastroenterology',
        'Diagnosis and treatment of digestive system disorders.'
      ],
      [
        'DEP6',
        'Orthopedics',
        'Care for bone, joint, and muscle problems and injuries.'
      ],
    ];
    for (final d in deps) {
      await _deps.put(
          d[0], Department(id: d[0], name: d[1], description: d[2]).toMap());
    }

    final dAhmed =
        await _addDoctor('Dr. Ahmed Ali', 'DEP1', 'dr.ahmed@smartcare.demo');
    await _addDoctor('Dr. Layla Karim', 'DEP2', 'dr.layla@smartcare.demo');
    await _addDoctor('Dr. Omar Salem', 'DEP3', 'dr.omar@smartcare.demo');
    await _addDoctor('Dr. Noor Jasim', 'DEP4', 'dr.noor@smartcare.demo');
    await _addDoctor('Dr. Hiba Mahdi', 'DEP5', 'dr.hiba@smartcare.demo');
    await _addDoctor('Dr. Ali Najm', 'DEP6', 'dr.ali@smartcare.demo');

    Future<Patient> pat(String name, String nid, String dob, String g,
            String phone, String email) =>
        registerPatient(
          fullName: name,
          nationalId: nid,
          dob: dob,
          gender: g,
          phone: phone,
          email: email,
          address: 'Demo address (fictional)',
          password: '1234',
        );

    final p1 = await pat('Ali Hassan', '19680101001', '1968-03-12', 'Male',
        '0770 000 0001', 'ali@smartcare.demo');
    final p2 = await pat('Sara Ahmed', '19810202002', '1981-07-25', 'Female',
        '0770 000 0002', 'sara@smartcare.demo');
    final p3 = await pat('Omar Kareem', '19650303003', '1965-11-02', 'Male',
        '0770 000 0003', 'omar@smartcare.demo');

    await _seedVitals(p1.id,
        hr: 72, sys: 118, dia: 76, spo2: 98, temp: 36.7, glucose: 95);
    await _seedVitals(p2.id,
        hr: 88, sys: 143, dia: 92, spo2: 96, temp: 36.9, glucose: 130);
    await _seedVitals(p3.id,
        hr: 118, sys: 150, dia: 95, spo2: 88, temp: 37.8, glucose: 160);

    final now = DateTime.now();
    final today = ymd(now);
    final tomorrow = ymd(now.add(const Duration(days: 1)));
    final in2 = ymd(now.add(const Duration(days: 2)));
    await addAppointment(
        patientId: p1.id,
        doctorId: dAhmed,
        departmentId: 'DEP1',
        date: today,
        time: '09:00 AM',
        reason: 'Follow-up',
        status: kConfirmed);
    await addAppointment(
        patientId: p2.id,
        doctorId: dAhmed,
        departmentId: 'DEP1',
        date: today,
        time: '10:00 AM',
        reason: 'Consultation',
        status: kConfirmed);
    await addAppointment(
        patientId: p3.id,
        doctorId: dAhmed,
        departmentId: 'DEP1',
        date: today,
        time: '11:00 AM',
        reason: 'Follow-up',
        status: kConfirmed);
    await addAppointment(
        patientId: p1.id,
        doctorId: dAhmed,
        departmentId: 'DEP1',
        date: tomorrow,
        time: '02:00 PM',
        reason: 'Virtual consultation request');
    await addAppointment(
        patientId: p2.id,
        doctorId: dAhmed,
        departmentId: 'DEP1',
        date: in2,
        time: '01:00 PM',
        reason: 'Review test results');
  }
}
