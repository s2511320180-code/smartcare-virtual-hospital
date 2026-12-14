import 'package:flutter/material.dart';
import '../db.dart';
import '../models.dart';
import '../state.dart';
import '../theme.dart';
import '../utils.dart';
import '../widgets/common.dart';

class BookingScreen extends StatefulWidget {
  final String? initialDepartmentId;
  const BookingScreen({super.key, this.initialDepartmentId});

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  String? _depId;
  String? _doctorId;
  DateTime _date = DateTime.now().add(const Duration(days: 1));
  String? _slot;
  final _reason = TextEditingController();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _depId = widget.initialDepartmentId;
  }

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  bool _isPast(String slot) {
    final now = DateTime.now();
    final sameDay = ymd(_date) == ymd(now);
    return sameDay && (kSlotHour[slot] ?? 0) <= now.hour;
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 90)),
    );
    if (d != null) {
      setState(() {
        _date = d;
        _slot = null;
      });
    }
  }

  Future<void> _book() async {
    final s = appState.session!;
    if (_depId == null || _doctorId == null || _slot == null) {
      showMsg(context, 'Please select a department, doctor and time.',
          error: true);
      return;
    }
    setState(() => _busy = true);
    try {
      await Db.addAppointment(
        patientId: s.id,
        doctorId: _doctorId!,
        departmentId: _depId!,
        date: ymd(_date),
        time: _slot!,
        reason: _reason.text.trim(),
      );
      if (!mounted) return;
      showMsg(context, 'Appointment request submitted. Status: Pending.');
      setState(() {
        _slot = null;
        _reason.clear();
      });
    } on DbException catch (e) {
      if (mounted) showMsg(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = appState.session;
    if (s == null) {
      return const LockedPage(
          message:
              'Please log in or create a patient account to book an appointment.');
    }
    if (!s.isPatient) {
      return const LockedPage(
        message:
            'Appointment booking is available for patient accounts. Doctors manage requests from the dashboard.',
        showLogin: false,
      );
    }

    final deps = Db.departments();
    final doctors = _depId == null ? <Doctor>[] : Db.doctorsByDept(_depId!);
    final taken =
        _doctorId == null ? <String>{} : Db.bookedSlots(_doctorId!, ymd(_date));

    final form = AppCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Appointment Booking',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: 18),
          DropdownButtonFormField<String>(
            initialValue: _depId,
            isExpanded: true,
            decoration: fieldDeco('Select Department',
                icon: Icons.local_hospital_outlined),
            items: [
              for (final d in deps)
                DropdownMenuItem(value: d.id, child: Text(d.name)),
            ],
            onChanged: (v) => setState(() {
              _depId = v;
              _doctorId = null;
              _slot = null;
            }),
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            initialValue: _doctorId,
            isExpanded: true,
            decoration: fieldDeco('Select Doctor',
                icon: Icons.medical_services_outlined),
            items: [
              for (final d in doctors)
                DropdownMenuItem(value: d.id, child: Text(d.name)),
            ],
            onChanged: doctors.isEmpty
                ? null
                : (v) => setState(() {
                      _doctorId = v;
                      _slot = null;
                    }),
          ),
          const SizedBox(height: 14),
          InkWell(
            onTap: _pickDate,
            child: InputDecorator(
              decoration:
                  fieldDeco('Select Date', icon: Icons.calendar_today_outlined),
              child: Text(fmtDate(_date)),
            ),
          ),
          const SizedBox(height: 16),
          const Text('Select Time',
              style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Wrap(spacing: 10, runSpacing: 10, children: [
            for (final t in kSlots)
              ChoiceChip(
                label: Text(t),
                selected: _slot == t,
                onSelected:
                    (_doctorId == null || _isPast(t) || taken.contains(t))
                        ? null
                        : (_) => setState(() => _slot = t),
              ),
          ]),
          if (_doctorId == null)
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Text('Choose a doctor to see available times.',
                  style: TextStyle(color: AppColors.muted, fontSize: 12)),
            ),
          const SizedBox(height: 14),
          TextField(
            controller: _reason,
            decoration: fieldDeco('Reason for visit (optional)',
                icon: Icons.notes_outlined),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: filledStyle(),
              onPressed: _busy ? null : _book,
              icon: const Icon(Icons.event_available),
              label: const Text('Book Appointment'),
            ),
          ),
        ],
      ),
    );

    final promo = AppCard(
      color: const Color(0xFFEAF2FF),
      padding: const EdgeInsets.all(24),
      child: const Column(children: [
        IconBadge(
            icon: Icons.calendar_month, color: AppColors.primary, size: 80),
        SizedBox(height: 14),
        Text('Book Your\nAppointment',
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: AppColors.primaryDark)),
        SizedBox(height: 10),
        Text(
            'Schedule a consultation with our specialist doctors easily and anytime.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.muted)),
      ]),
    );

    final mine = Db.appointments(patientId: s.id);

    return PageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(builder: (context, c) {
            if (c.maxWidth >= 900) {
              return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(width: 320, child: promo),
                    const SizedBox(width: 20),
                    Expanded(child: form),
                  ]);
            }
            return form;
          }),
          const SizedBox(height: 24),
          const SectionTitle('My Appointments'),
          const SizedBox(height: 10),
          if (mine.isEmpty)
            const AppCard(
                child: Text('No appointments yet.',
                    style: TextStyle(color: AppColors.muted)))
          else
            for (final a in mine)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: AppCard(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(children: [
                    IconBadge(
                        icon: deptIcon(a.departmentId),
                        color: deptColor(a.departmentId),
                        size: 42),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(Db.doctorById(a.doctorId)?.name ?? 'Doctor',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700)),
                          Text('${fmtDate(a.when)} - ${a.time} - ${a.reason}',
                              style: const TextStyle(
                                  color: AppColors.muted, fontSize: 12)),
                        ],
                      ),
                    ),
                    StatusChip(
                        label: a.status, color: appointmentColor(a.status)),
                    if (a.status == kPending || a.status == kConfirmed)
                      IconButton(
                        tooltip: 'Cancel appointment',
                        icon: const Icon(Icons.close, color: AppColors.red),
                        onPressed: () async {
                          await Db.updateAppointmentStatus(a.id, kCancelled);
                          if (mounted) setState(() {});
                        },
                      ),
                  ]),
                ),
              ),
        ],
      ),
    );
  }
}
