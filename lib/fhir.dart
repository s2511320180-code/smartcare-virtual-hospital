import 'dart:convert';
import 'package:http/http.dart' as http;
import 'db.dart';
import 'models.dart';

class FhirException implements Exception {
  final String message;
  FhirException(this.message);
  @override
  String toString() => message;
}

class SyncResult {
  final int patients, practitioners, appointments, observations;
  const SyncResult(
      this.patients, this.practitioners, this.appointments, this.observations);
  int get total => patients + practitioners + appointments + observations;
}

class PendingCounts {
  final int patients, practitioners, appointments, vitals;
  const PendingCounts(
      this.patients, this.practitioners, this.appointments, this.vitals);
  int get total => patients + practitioners + appointments + vitals;
}

/// One request inside a FHIR transaction Bundle.
class _Op {
  final String method; // POST | PUT
  final String url;
  final Map<String, dynamic> resource;
  final String? ifNoneExist;
  final void Function(String? serverId) onDone;
  _Op(this.method, this.url, this.resource, this.onDone, {this.ifNoneExist});
}

/// Pure mappers (local model -> FHIR R4 resource). Easy to unit-test.
class FhirMap {
  static const _ucum = 'http://unitsofmeasure.org';
  static const _loinc = 'http://loinc.org';

  static String sys(String install, String kind) => 'urn:smartcare:$install/$kind';

  static Map<String, dynamic> patient(Patient p, String install) => {
        'resourceType': 'Patient',
        'identifier': [
          {'system': sys(install, 'patient-id'), 'value': p.id}
        ],
        'active': true,
        // Privacy: phone, email, address, national ID and password are NOT sent.
        'name': [
          {'text': p.fullName}
        ],
        'gender': p.gender.toLowerCase(),
        'birthDate': p.dob,
      };

  static Map<String, dynamic> practitioner(
          Doctor d, String? department, String install) =>
      {
        'resourceType': 'Practitioner',
        'identifier': [
          {'system': sys(install, 'doctor-id'), 'value': d.id}
        ],
        'active': true,
        'name': [
          {'text': d.name}
        ],
        if (department != null)
          'qualification': [
            {
              'code': {'text': 'Department of $department'}
            }
          ],
      };

  static String appointmentStatus(String local) {
    switch (local) {
      case kConfirmed:
        return 'booked';
      case kCancelled:
        return 'cancelled';
      case kCompleted:
        return 'fulfilled';
      default:
        return 'proposed';
    }
  }

  static Map<String, dynamic> appointment(Appointment a, String patientId,
      String practitionerId, String? department, String install,
      {String? serverId}) {
    final start = a.when.toUtc();
    return {
      'resourceType': 'Appointment',
      if (serverId != null) 'id': serverId,
      'identifier': [
        {'system': sys(install, 'appointment-id'), 'value': a.id}
      ],
      'status': appointmentStatus(a.status),
      if (department != null)
        'serviceType': [
          {'text': department}
        ],
      'description': a.reason,
      'start': start.toIso8601String(),
      'end': start.add(const Duration(minutes: 30)).toIso8601String(),
      'participant': [
        {
          'actor': {'reference': 'Patient/$patientId'},
          'status': 'accepted'
        },
        {
          'actor': {'reference': 'Practitioner/$practitionerId'},
          'status': 'accepted'
        },
      ],
    };
  }

  static Map<String, dynamic> _obs(Vital v, String patientRef, String install,
      String suffix, String code, String display) {
    return {
      'resourceType': 'Observation',
      'identifier': [
        {'system': sys(install, 'vital-id'), 'value': '${v.id}-$suffix'}
      ],
      'status': 'final',
      'category': [
        {
          'coding': [
            {
              'system':
                  'http://terminology.hl7.org/CodeSystem/observation-category',
              'code': 'vital-signs',
              'display': 'Vital Signs'
            }
          ]
        }
      ],
      'code': {
        'coding': [
          {'system': _loinc, 'code': code, 'display': display}
        ],
        'text': display,
      },
      'subject': {'reference': patientRef},
      'effectiveDateTime': v.at.toUtc().toIso8601String(),
      'note': [
        {'text': 'Simulated demonstration data (educational prototype).'}
      ],
    };
  }

  static Map<String, dynamic> _qty(num value, String unit, String code) =>
      {'value': value, 'unit': unit, 'system': _ucum, 'code': code};

  /// One reading -> 4 or 5 Observations (HR, BP panel, SpO2, Temp, Glucose).
  static List<Map<String, dynamic>> observations(
      Vital v, String patientId, String install) {
    final ref = 'Patient/$patientId';
    final hr = _obs(v, ref, install, 'hr', '8867-4', 'Heart rate')
      ..['valueQuantity'] = _qty(v.hr, 'beats/minute', '/min');
    final bp = _obs(v, ref, install, 'bp', '85354-9', 'Blood pressure panel')
      ..['component'] = [
        {
          'code': {
            'coding': [
              {'system': _loinc, 'code': '8480-6', 'display': 'Systolic blood pressure'}
            ]
          },
          'valueQuantity': _qty(v.sys, 'mmHg', 'mm[Hg]'),
        },
        {
          'code': {
            'coding': [
              {'system': _loinc, 'code': '8462-4', 'display': 'Diastolic blood pressure'}
            ]
          },
          'valueQuantity': _qty(v.dia, 'mmHg', 'mm[Hg]'),
        },
      ];
    final spo2 = _obs(v, ref, install, 'spo2', '59408-5',
        'Oxygen saturation in Arterial blood by Pulse oximetry')
      ..['valueQuantity'] = _qty(v.spo2, '%', '%');
    final temp = _obs(v, ref, install, 'temp', '8310-5', 'Body temperature')
      ..['valueQuantity'] = _qty(v.temp, 'degree Celsius', 'Cel');
    return [
      hr,
      bp,
      spo2,
      temp,
      if (v.glucose != null)
        _obs(v, ref, install, 'glu', '2339-0', 'Glucose [Mass/volume] in Blood')
          ..['valueQuantity'] = _qty(v.glucose!, 'mg/dL', 'mg/dL'),
    ];
  }
}

class FhirSync {
  FhirSync._();

  /// Hive writes started by callbacks; awaited after every transaction.
  static final List<Future<void>> _writes = [];
  static void _w(Future<void> f) => _writes.add(f);

  static const _headers = {
    'Content-Type': 'application/fhir+json',
    'Accept': 'application/fhir+json',
  };

  static String get _base => Db.syncBase.replaceAll(RegExp(r'/+$'), '');

  // ------------------------------------------------------------- pending
  static PendingCounts pending() {
    var pat = 0, doc = 0, app = 0, vit = 0;
    for (final p in Db.patients()) {
      if (Db.fhirId('Patient:${p.id}') == null) pat++;
      vit += Db.unsyncedVitals(p.id).length;
    }
    for (final d in Db.doctors()) {
      if (Db.fhirId('Practitioner:${d.id}') == null) doc++;
    }
    for (final a in Db.appointments()) {
      if (Db.fhirId('Appointment:${a.id}') == null ||
          Db.syncedStatus(a.id) != a.status) {
        app++;
      }
    }
    return PendingCounts(pat, doc, app, vit);
  }

  // ---------------------------------------------------------- connection
  static Future<String> testConnection() async {
    try {
      final res = await http
          .get(Uri.parse('$_base/metadata?_summary=true'),
              headers: const {'Accept': 'application/fhir+json'})
          .timeout(const Duration(seconds: 20));
      if (res.statusCode != 200) {
        throw FhirException('Server answered HTTP ${res.statusCode}.');
      }
      final j = jsonDecode(res.body) as Map<String, dynamic>;
      return 'Connected. FHIR version ${j['fhirVersion'] ?? '?'}, software ${(j['software'] as Map?)?['name'] ?? 'unknown'}.';
    } on FhirException {
      rethrow;
    } catch (e) {
      throw FhirException('Cannot reach the server: $e');
    }
  }

  // -------------------------------------------------------------- bundle
  static String _issue(String body) {
    try {
      final j = jsonDecode(body) as Map<String, dynamic>;
      final issues = j['issue'] as List?;
      if (issues != null && issues.isNotEmpty) {
        final i = issues.first as Map;
        return '${i['diagnostics'] ?? i['details']?['text'] ?? i['code']}';
      }
    } catch (_) {}
    return body.length > 160 ? body.substring(0, 160) : body;
  }

  static String? _idFromLocation(String loc) {
    final m = RegExp(
            r'(?:Patient|Practitioner|Appointment|Observation)/([^/]+)')
        .firstMatch(loc);
    return m?.group(1);
  }

  /// Sends one atomic transaction and calls each op's callback on success.
  static Future<void> _send(List<_Op> ops) async {
    if (ops.isEmpty) return;
    final bundle = {
      'resourceType': 'Bundle',
      'type': 'transaction',
      'entry': [
        for (final o in ops)
          {
            'resource': o.resource,
            'request': {
              'method': o.method,
              'url': o.url,
              if (o.ifNoneExist != null) 'ifNoneExist': o.ifNoneExist,
            },
          }
      ],
    };
    http.Response res;
    try {
      res = await http
          .post(Uri.parse(_base),
              headers: _headers, body: jsonEncode(bundle))
          .timeout(const Duration(seconds: 45));
    } catch (e) {
      throw FhirException('Network error: $e');
    }
    if (res.statusCode >= 300) {
      throw FhirException('HTTP ${res.statusCode}: ${_issue(res.body)}');
    }
    final j = jsonDecode(res.body) as Map<String, dynamic>;
    final entries = (j['entry'] as List?) ?? const [];
    for (var i = 0; i < ops.length; i++) {
      String? id;
      if (i < entries.length) {
        final resp = (entries[i] as Map)['response'] as Map?;
        id = _idFromLocation('${resp?['location'] ?? ''}');
      }
      ops[i].onDone(id);
    }
    await Future.wait(_writes);
    _writes.clear();
  }

  static String _cond(String system, String value) =>
      'identifier=${Uri.encodeQueryComponent('$system|$value')}';

  // ---------------------------------------------------------------- sync
  static Future<SyncResult> syncNow({int maxReadingsPerPatient = 15}) async {
    if (!Db.syncEnabled) {
      throw FhirException('FHIR sync is turned off.');
    }
    final install = await Db.installId();
    var nPat = 0, nDoc = 0, nApp = 0, nObs = 0;

    // ---- Stage 1: Patients + Practitioners (need server ids first)
    final stage1 = <_Op>[];
    for (final p in Db.patients()) {
      if (Db.fhirId('Patient:${p.id}') != null) continue;
      stage1.add(_Op(
        'POST',
        'Patient',
        FhirMap.patient(p, install),
        (id) {
          if (id != null) {
            _w(Db.setFhirId('Patient:${p.id}', id));
            nPat++;
          }
        },
        ifNoneExist: _cond(FhirMap.sys(install, 'patient-id'), p.id),
      ));
    }
    for (final d in Db.doctors()) {
      if (Db.fhirId('Practitioner:${d.id}') != null) continue;
      final dep = Db.departmentById(d.departmentId)?.name;
      stage1.add(_Op(
        'POST',
        'Practitioner',
        FhirMap.practitioner(d, dep, install),
        (id) {
          if (id != null) {
            _w(Db.setFhirId('Practitioner:${d.id}', id));
            nDoc++;
          }
        },
        ifNoneExist: _cond(FhirMap.sys(install, 'doctor-id'), d.id),
      ));
    }
    for (final chunk in _chunk(stage1.map((o) => [o]).toList(), 40)) {
      await _send(chunk);
    }

    // ---- Stage 2: Appointments + Observations (reference the server ids)
    final groups = <List<_Op>>[];
    for (final a in Db.appointments()) {
      final pid = Db.fhirId('Patient:${a.patientId}');
      final did = Db.fhirId('Practitioner:${a.doctorId}');
      if (pid == null || did == null) continue;
      final dep = Db.departmentById(a.departmentId)?.name;
      final existing = Db.fhirId('Appointment:${a.id}');
      if (existing == null) {
        groups.add([
          _Op(
            'POST',
            'Appointment',
            FhirMap.appointment(a, pid, did, dep, install),
            (id) {
              if (id != null) {
                _w(Db.setFhirId('Appointment:${a.id}', id));
                _w(Db.setSyncedStatus(a.id, a.status));
                nApp++;
              }
            },
            ifNoneExist: _cond(FhirMap.sys(install, 'appointment-id'), a.id),
          )
        ]);
      } else if (Db.syncedStatus(a.id) != a.status) {
        groups.add([
          _Op(
            'PUT',
            'Appointment/$existing',
            FhirMap.appointment(a, pid, did, dep, install, serverId: existing),
            (_) {
              _w(Db.setSyncedStatus(a.id, a.status));
              nApp++;
            },
          )
        ]);
      }
    }
    for (final p in Db.patients()) {
      final pid = Db.fhirId('Patient:${p.id}');
      if (pid == null) continue;
      final pending = Db.unsyncedVitals(p.id);
      final latest = pending.length > maxReadingsPerPatient
          ? pending.sublist(pending.length - maxReadingsPerPatient)
          : pending;
      for (final v in latest) {
        final obs = FhirMap.observations(v, pid, install);
        groups.add([
          for (var i = 0; i < obs.length; i++)
            _Op(
              'POST',
              'Observation',
              obs[i],
              (_) {
                nObs++;
                if (i == obs.length - 1) _w(Db.setVitalSynced(v.id));
              },
              ifNoneExist: _cond(FhirMap.sys(install, 'vital-id'),
                  ((obs[i]['identifier'] as List).first as Map)['value'] as String),
            )
        ]);
      }
    }
    for (final chunk in _chunk(groups, 40)) {
      await _send(chunk);
    }

    await Db.setLastSync(DateTime.now());
    return SyncResult(nPat, nDoc, nApp, nObs);
  }

  /// Packs groups of ops into chunks of at most [max] ops, never splitting a group.
  static List<List<_Op>> _chunk(List<List<_Op>> groups, int max) {
    final out = <List<_Op>>[];
    var cur = <_Op>[];
    for (final g in groups) {
      if (cur.isNotEmpty && cur.length + g.length > max) {
        out.add(cur);
        cur = <_Op>[];
      }
      cur.addAll(g);
    }
    if (cur.isNotEmpty) out.add(cur);
    return out;
  }
}
