const kSlots = [
  '09:00 AM',
  '10:00 AM',
  '11:00 AM',
  '01:00 PM',
  '02:00 PM',
  '03:00 PM',
];

const kSlotHour = {
  '09:00 AM': 9,
  '10:00 AM': 10,
  '11:00 AM': 11,
  '01:00 PM': 13,
  '02:00 PM': 14,
  '03:00 PM': 15,
};

const kPending = 'Pending';
const kConfirmed = 'Confirmed';
const kCancelled = 'Cancelled';
const kCompleted = 'Completed';

class Department {
  final String id, name, description;
  const Department(
      {required this.id, required this.name, required this.description});

  Map<String, dynamic> toMap() =>
      {'id': id, 'name': name, 'description': description};

  factory Department.fromMap(Map<String, dynamic> m) => Department(
      id: m['id'], name: m['name'], description: m['description']);
}

class Doctor {
  final String id, name, departmentId, email, passHash;
  const Doctor({
    required this.id,
    required this.name,
    required this.departmentId,
    required this.email,
    required this.passHash,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'departmentId': departmentId,
        'email': email,
        'passHash': passHash,
      };

  factory Doctor.fromMap(Map<String, dynamic> m) => Doctor(
        id: m['id'],
        name: m['name'],
        departmentId: m['departmentId'],
        email: m['email'],
        passHash: m['passHash'],
      );
}

class Patient {
  final String id, fullName, nationalId, dob, gender, phone, email, address;
  final String passHash;
  const Patient({
    required this.id,
    required this.fullName,
    required this.nationalId,
    required this.dob,
    required this.gender,
    required this.phone,
    required this.email,
    required this.address,
    required this.passHash,
  });

  int get age {
    final b = DateTime.tryParse(dob);
    if (b == null) return 0;
    final n = DateTime.now();
    var a = n.year - b.year;
    if (n.month < b.month || (n.month == b.month && n.day < b.day)) a--;
    return a;
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'fullName': fullName,
        'nationalId': nationalId,
        'dob': dob,
        'gender': gender,
        'phone': phone,
        'email': email,
        'address': address,
        'passHash': passHash,
      };

  factory Patient.fromMap(Map<String, dynamic> m) => Patient(
        id: m['id'],
        fullName: m['fullName'],
        nationalId: m['nationalId'],
        dob: m['dob'],
        gender: m['gender'],
        phone: m['phone'],
        email: m['email'],
        address: m['address'],
        passHash: m['passHash'],
      );
}

class Appointment {
  final String id, patientId, doctorId, departmentId, date, time, status, reason;
  const Appointment({
    required this.id,
    required this.patientId,
    required this.doctorId,
    required this.departmentId,
    required this.date,
    required this.time,
    required this.status,
    required this.reason,
  });

  DateTime get when {
    final d = DateTime.parse(date);
    return DateTime(d.year, d.month, d.day, kSlotHour[time] ?? 0);
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'patientId': patientId,
        'doctorId': doctorId,
        'departmentId': departmentId,
        'date': date,
        'time': time,
        'status': status,
        'reason': reason,
      };

  factory Appointment.fromMap(Map<String, dynamic> m) => Appointment(
        id: m['id'],
        patientId: m['patientId'],
        doctorId: m['doctorId'],
        departmentId: m['departmentId'],
        date: m['date'],
        time: m['time'],
        status: m['status'],
        reason: m['reason'] ?? '',
      );
}

class Vital {
  final String id, patientId;
  final DateTime at;
  final int hr, sys, dia, spo2;
  final double temp;
  final int? glucose;
  const Vital({
    required this.id,
    required this.patientId,
    required this.at,
    required this.hr,
    required this.sys,
    required this.dia,
    required this.spo2,
    required this.temp,
    this.glucose,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'patientId': patientId,
        'at': at.toIso8601String(),
        'hr': hr,
        'sys': sys,
        'dia': dia,
        'spo2': spo2,
        'temp': temp,
        'glucose': glucose,
      };

  factory Vital.fromMap(Map<String, dynamic> m) => Vital(
        id: m['id'],
        patientId: m['patientId'],
        at: DateTime.parse(m['at']),
        hr: m['hr'],
        sys: m['sys'],
        dia: m['dia'],
        spo2: m['spo2'],
        temp: (m['temp'] as num).toDouble(),
        glucose: m['glucose'],
      );
}
