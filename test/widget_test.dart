import 'package:flutter_test/flutter_test.dart';
import 'package:smartcare_virtual_hospital/fhir.dart';
import 'package:smartcare_virtual_hospital/health.dart';
import 'package:smartcare_virtual_hospital/models.dart';

Vital _v({int hr = 72, int sys = 118, int dia = 76, int spo2 = 98, double temp = 36.7}) =>
    Vital(
      id: 'V1',
      patientId: 'P001',
      at: DateTime(2026, 12, 13, 10),
      hr: hr,
      sys: sys,
      dia: dia,
      spo2: spo2,
      temp: temp,
    );

void main() {
  fhirTests();
  test('normal vitals are Stable', () {
    expect(assess(_v()), VitalLevel.normal);
    expect(statusLabel(assess(_v())), 'Stable');
  });

  test('low SpO2 is Critical', () {
    expect(assess(_v(spo2: 88)), VitalLevel.critical);
  });

  test('high blood pressure is a warning', () {
    expect(assess(_v(sys: 145)), VitalLevel.warning);
    expect(flagged(_v(sys: 145)), ['Blood pressure']);
  });
}

void fhirTests() {
  group('FHIR mapping', () {
    test('appointment status mapping', () {
      expect(FhirMap.appointmentStatus(kPending), 'proposed');
      expect(FhirMap.appointmentStatus(kConfirmed), 'booked');
      expect(FhirMap.appointmentStatus(kCancelled), 'cancelled');
    });

    test('a reading becomes 4 observations (5 with glucose)', () {
      final v = _v();
      expect(FhirMap.observations(v, 'p1', 'abc').length, 4);
      final g = Vital(
        id: 'V2',
        patientId: 'P001',
        at: DateTime(2026, 12, 13),
        hr: 70,
        sys: 120,
        dia: 80,
        spo2: 97,
        temp: 36.6,
        glucose: 95,
      );
      expect(FhirMap.observations(g, 'p1', 'abc').length, 5);
    });

    test('patient resource leaves out contact details', () {
      const p = Patient(
        id: 'P001',
        fullName: 'Ali Hassan',
        nationalId: '123',
        dob: '1968-03-12',
        gender: 'Male',
        phone: '0770',
        email: 'a@b.c',
        address: 'x',
        passHash: 'h',
      );
      final r = FhirMap.patient(p, 'abc');
      expect(r['resourceType'], 'Patient');
      expect(r['gender'], 'male');
      expect(r.containsKey('telecom'), false);
      expect(r.containsKey('address'), false);
    });
  });
}
