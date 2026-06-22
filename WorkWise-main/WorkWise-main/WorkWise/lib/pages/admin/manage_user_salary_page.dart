// lib/pages/manage_user_salary_page.dart
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../services/salary_repository.dart';

const Color kPrimary = Color(0xFF0E2A57);
const Color kPrimaryDark = Color.fromARGB(255, 29, 73, 145);
const Color kSurface = Color(0xFFF6F7FB);

class ManageUserSalaryPage extends StatefulWidget {
  final String userId;
  final String userName;

  const ManageUserSalaryPage({
    super.key,
    required this.userId,
    required this.userName,
  });

  @override
  State<ManageUserSalaryPage> createState() => _ManageUserSalaryPageState();
}

class _ManageUserSalaryPageState extends State<ManageUserSalaryPage> {
  final _repo = SalaryRepository();
  final _now = DateTime.now();
  final _fmt = NumberFormat.currency(symbol: '₹', decimalDigits: 0);

  late TextEditingController _perDayCtrl;
  late TextEditingController _daysCtrl;
  late TextEditingController _bonusCtrl;

  SalaryProfile? _profile;
  int _approvedUnpaid = 0;
  int _manualUnpaid = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _perDayCtrl = TextEditingController();
    _daysCtrl = TextEditingController();
    _bonusCtrl = TextEditingController();
    _init();
  }

  @override
  void dispose() {
    _perDayCtrl.dispose();
    _daysCtrl.dispose();
    _bonusCtrl.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    try {
      final profile = await _repo.getOrCreateProfile(widget.userId);
      final approved = await _repo.countApprovedUnpaidForMonth(widget.userId, _now);

      if (!mounted) return;
      setState(() {
        _profile = profile;
        _approvedUnpaid = approved;
        _perDayCtrl.text = profile.basePerDay.toStringAsFixed(0);
        _daysCtrl.text = profile.workingDays.toString();
        _bonusCtrl.text = '';
        _manualUnpaid = 0;
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Failed to load salary data: $e')));
      }
      if (mounted) setState(() => _loading = false);
    }
  }

  // ─── Derived values ──────────────────────────────────────────────

  double get _basePerDay => double.tryParse(_perDayCtrl.text.trim()) ?? 0;
  int get _workingDays => int.tryParse(_daysCtrl.text.trim()) ?? 0;
  double get _bonus => double.tryParse(_bonusCtrl.text.trim()) ?? 0;

  int get _totalUnpaid => _approvedUnpaid + _manualUnpaid;
  double get _monthlyBase => _basePerDay * _workingDays;
  double get _deduction => _totalUnpaid * _basePerDay;
  double get _netSalary =>
      (_monthlyBase + _bonus - _deduction).clamp(0, double.infinity);

  // ─── Save ────────────────────────────────────────────────────────

  Future<void> _save() async {
    try {
      await _repo.updateSalaryProfile(
        userId: widget.userId,
        basePerDay: _basePerDay,
        workingDays: _workingDays,
      );

      await _repo.savePayrollMonth(
        userId: widget.userId,
        month: _now,
        basePerDay: _basePerDay,
        workingDays: _workingDays,
        bonus: _bonus,
        manualUnpaid: _manualUnpaid,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Salary saved successfully')));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Save failed: $e')));
      }
    }
  }

  // ─── UI ──────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    if (_loading || _profile == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final monthLabel = DateFormat.yMMMM().format(DateTime(_now.year, _now.month));
    final width = MediaQuery.of(context).size.width;
    final pad = width < 380 ? 12.0 : 16.0;

    return Scaffold(
      backgroundColor: kSurface,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        title: Text('${widget.userName} — Salary',
            style: const TextStyle(fontWeight: FontWeight.w700)),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [kPrimary, kPrimaryDark],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.fromLTRB(pad, 12, pad, 24),
          children: [
            Text('Current Month ($monthLabel)',
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            const SizedBox(height: 8),
            _editorCard(),
            const SizedBox(height: 16),
            Text('History',
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            const SizedBox(height: 8),
            _historyList(),
          ],
        ),
      ),
    );
  }

  // ─── Editor Card ────────────────────────────────────────────────

  Widget _editorCard() {
    return LayoutBuilder(builder: (context, constraints) {
      final isNarrow = constraints.maxWidth < 420;

      Widget row1() => isNarrow
          ? Column(children: [
        _numField(_daysCtrl, 'Working Days', Icons.calendar_month),
        const SizedBox(height: 8),
        _numField(_perDayCtrl, 'Base Salary / Day (₹)', Icons.payments),
      ])
          : Row(children: [
        Expanded(child: _numField(_daysCtrl, 'Working Days', Icons.calendar_month)),
        const SizedBox(width: 12),
        Expanded(child: _numField(_perDayCtrl, 'Base Salary / Day (₹)', Icons.payments)),
      ]);

      Widget row2() => isNarrow
          ? Column(children: [
        _numField(_bonusCtrl, 'Bonus (₹)', Icons.card_giftcard),
        const SizedBox(height: 8),
        _manualUnpaidPicker(),
      ])
          : Row(children: [
        Expanded(child: _numField(_bonusCtrl, 'Bonus (₹)', Icons.card_giftcard)),
        const SizedBox(width: 12),
        Expanded(child: _manualUnpaidPicker()),
      ]);

      return Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [kPrimary.withOpacity(0.03), Colors.white],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE8ECEF)),
        ),
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            row1(),
            const SizedBox(height: 12),
            row2(),
            const SizedBox(height: 12),
            _statRow('Approved unpaid leaves', '$_approvedUnpaid'),
            _statRow('Total unpaid leaves', '$_totalUnpaid'),
            const Divider(height: 24),
            _statRow('Monthly Base', _fmt.format(_monthlyBase)),
            _statRow('Deduction', '- ${_fmt.format(_deduction)}'),
            _statRow('Final Salary', _fmt.format(_netSalary), bold: true),
            const SizedBox(height: 14),
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: kPrimary,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
                onPressed: _save,
                icon: const Icon(Icons.save),
                label: const Text('Save'),
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _numField(TextEditingController c, String label, IconData icon) {
    return TextField(
      controller: c,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: kPrimary, size: 20),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
      onChanged: (_) => setState(() {}),
    );
  }

  Widget _manualUnpaidPicker() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE8ECEF)),
        color: Colors.white,
      ),
      child: Row(
        children: [
          const Expanded(
              child: Text('Manual unpaid', style: TextStyle(fontWeight: FontWeight.w600))),
          IconButton(
            icon: const Icon(Icons.remove_circle_outline, color: kPrimary),
            onPressed: () => setState(() {
              if (_manualUnpaid > 0) _manualUnpaid--;
            }),
          ),
          Text('$_manualUnpaid', style: const TextStyle(fontWeight: FontWeight.w700)),
          IconButton(
            icon: const Icon(Icons.add_circle_outline, color: kPrimary),
            onPressed: () => setState(() => _manualUnpaid++),
          ),
        ],
      ),
    );
  }

  Widget _statRow(String label, String value, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: const TextStyle(color: Colors.black54))),
          Text(
            value,
            style: TextStyle(fontWeight: bold ? FontWeight.w700 : FontWeight.w600),
          ),
        ],
      ),
    );
  }

  // ─── History ─────────────────────────────────────────────────────

  Widget _historyList() {
    return StreamBuilder(
      stream: _repo.streamPayrollMonths(widget.userId),
      builder: (context, snap) {
        if (!snap.hasData) return const LinearProgressIndicator();
        final docs = snap.data!;
        if (docs.isEmpty) return const Text('No payroll records yet.');

        return ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: docs.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (_, i) {
            final m = docs[i].data();
            final month = m['month'] ?? '';
            final net = m['netSalary'] ?? 0;
            return ListTile(
              title: Text(month),
              trailing: Text(_fmt.format(net),
                  style: const TextStyle(fontWeight: FontWeight.w700)),
            );
          },
        );
      },
    );
  }
}
