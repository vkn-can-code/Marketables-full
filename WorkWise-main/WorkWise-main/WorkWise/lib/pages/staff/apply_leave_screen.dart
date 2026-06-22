// lib/screens/apply_leave_screen.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/leave_request.dart';
import '../../services/leave_repository.dart';

const Color kPrimary = Color(0xFF0E2A57);
const Color kPrimaryDark = Color.fromARGB(255, 29, 73, 145);
const Color kSurface = Color(0xFFF6F7FB);

class ApplyLeaveScreen extends StatefulWidget {
  final String userId;
  final String userName;
  final String officeId;

  const ApplyLeaveScreen({
    super.key,
    required this.userId,
    required this.userName,
    required this.officeId,
  });

  @override
  State<ApplyLeaveScreen> createState() => _ApplyLeaveScreenState();
}

class _ApplyLeaveScreenState extends State<ApplyLeaveScreen> {
  final _repo = LeaveRepository();
  final _formKey = GlobalKey<FormState>();

  final _desc = TextEditingController();
  final _categories = const ['Sick Leave', 'Casual Leave'];

  String _category = 'Sick Leave';
  DateTimeRange? _range;
  bool _submitting = false;

  // ---- helpers ----
  int _rangeDaysCount() {
    if (_range == null) return 0;
    final start = DateTime(_range!.start.year, _range!.start.month, _range!.start.day);
    final end = DateTime(_range!.end.year, _range!.end.month, _range!.end.day);
    return end.difference(start).inDays + 1; // inclusive
  }

  bool get _needsMedicalForSickLeave => _category == 'Sick Leave' && _rangeDaysCount() > 1;

  Future<void> _ackMedicalRequired() async {
    if (!_needsMedicalForSickLeave) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      useRootNavigator: true,
      builder: (_) => AlertDialog(
        title: const Text('Medical Certificate Required'),
        content: const Text(
            'You selected Sick Leave for more than 1 day.\n\n'
                'Please submit a valid medical certificate to your senior. '
                'If you do not submit it, this leave will be treated as UNPAID.'),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
            style: ElevatedButton.styleFrom(backgroundColor: kPrimary),
            child: const Text('I Understand'),
          ),
        ],
      ),
    );
  }

  Future<double> _askHalfOrFullForSingleDay() async {
    final value = await showDialog<double>(
      context: context,
      barrierDismissible: false,
      useRootNavigator: true,
      builder: (_) => AlertDialog(
        title: const Text('Select Leave Amount'),
        content: const Text('Your duration is 1 day. Is it a half day or full day?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context, rootNavigator: true).pop(0.5),
            child: const Text('Half Day (0.5)'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context, rootNavigator: true).pop(1.0),
            style: ElevatedButton.styleFrom(backgroundColor: kPrimary),
            child: const Text('Full Day (1.0)'),
          ),
        ],
      ),
    );
    return value ?? 1.0;
  }

  Future<void> _pickRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 1),
      initialDateRange: _range ??
          DateTimeRange(
            start: DateTime(now.year, now.month, now.day),
            end: DateTime(now.year, now.month, now.day),
          ),
    );
    if (picked != null) setState(() => _range = picked);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_range == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select leave duration')),
      );
      return;
    }

    final daysCount = _rangeDaysCount();
    double amountDays;
    if (daysCount == 1) {
      amountDays = await _askHalfOrFullForSingleDay();
    } else {
      amountDays = daysCount.toDouble();
    }

    await _ackMedicalRequired();

    setState(() => _submitting = true);
    try {
      final lr = LeaveRequest(
        id: '',
        userId: widget.userId,
        userName: widget.userName,
        officeId: widget.officeId,
        category: _category,
        description: _desc.text.trim(),
        emergencyContact: '',
        fromDate: _range!.start,
        toDate: _range!.end,
        amountDays: amountDays,
        status: 'Pending',
        paid: null,
        createdAt: DateTime.now(),
        certificateRequired: _needsMedicalForSickLeave,
      );

      await _repo.create(lr);

      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Leave request submitted')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  String _fmt(DateTime d) => DateFormat('dd MMM').format(d);

  // UI helpers (visual only)
  InputDecoration _dec(String label, IconData icon) => InputDecoration(
    labelText: label,
    prefixIcon: Icon(icon, color: kPrimary),
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide.none,
    ),
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
  );

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      gradient: LinearGradient(colors: [Colors.white, kPrimary.withOpacity(0.02)], begin: Alignment.topLeft, end: Alignment.bottomRight),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: const Color(0xFFE8ECEF)),
      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8, offset: const Offset(0, 4))],
    );
  }

  Widget _sectionLabel(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(text, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: Colors.black54)),
  );

  @override
  Widget build(BuildContext context) {
    final durText = _range == null
        ? 'Select Duration'
        : '${_fmt(_range!.start)} - ${_fmt(_range!.end)} (${_rangeDaysCount()} day${_rangeDaysCount() == 1 ? '' : 's'})';

    final showHalfFullHint = _range != null && _rangeDaysCount() == 1;

    return Scaffold(
      backgroundColor: kSurface,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Apply For Leave',
          style: TextStyle(color: kPrimary, fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline, color: kPrimaryDark),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Fill the form and submit. Admin will review your request.')),
              );
            },
          )
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            // Visual card wrapping the category & duration
            Container(
              decoration: _cardDecoration(),
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _sectionLabel('Leave Details'),
                  DropdownButtonFormField<String>(
                    value: _category,
                    items: _categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                    onChanged: (v) => setState(() => _category = v ?? _category),
                    decoration: _dec('Leave Category', Icons.list_alt),
                  ),
                  const SizedBox(height: 12),

                  // Duration row with small caption and an icon button to pick
                  InkWell(
                    onTap: _pickRange,
                    child: InputDecorator(
                      decoration: _dec('Leave Duration', Icons.event),
                      child: Row(
                        children: [
                          Expanded(child: Text(durText, style: const TextStyle(color: Colors.black87))),
                          const SizedBox(width: 8),
                          Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: kPrimary.withOpacity(0.08),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(Icons.calendar_month, size: 18, color: kPrimary)),
                        ],
                      ),
                    ),
                  ),
                  if (_needsMedicalForSickLeave)
                    Padding(
                      padding: const EdgeInsets.only(top: 8.0),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Icon(Icons.medical_services_outlined, color: Colors.redAccent, size: 18),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Sick Leave > 1 day requires a medical certificate; otherwise leave will be unpaid.',
                              style: TextStyle(color: Colors.redAccent, fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (showHalfFullHint)
                    const Padding(
                      padding: EdgeInsets.only(top: 8.0),
                      child: Text(
                        'Single-day leave: you’ll choose 0.5 (half) or 1 (full) on submit.',
                        style: TextStyle(color: Colors.black54, fontSize: 12),
                      ),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Description card
            Container(
              decoration: _cardDecoration(),
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _sectionLabel('Reason / Description'),
                  TextFormField(
                    controller: _desc,
                    maxLines: 4,
                    decoration: _dec('Leave Description', Icons.description),
                    validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Gradient submit button (elongated)
            SizedBox(
              width: double.infinity,
              child: Container(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [kPrimary, kPrimaryDark]),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [BoxShadow(color: kPrimaryDark.withOpacity(0.16), blurRadius: 10, offset: const Offset(0, 6))],
                ),
                child: ElevatedButton.icon(
                  onPressed: _submitting ? null : _submit,
                  icon: const Icon(Icons.check, color: Colors.white),
                  label: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Text(_submitting ? 'Requesting...' : 'Request Leave', style: const TextStyle(color: Colors.white, fontSize: 16)),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
            ),

            if (_submitting)
              const Padding(
                padding: EdgeInsets.only(top: 12),
                child: Center(child: CircularProgressIndicator()),
              ),
          ]),
        ),
      ),
    );
  }
}
