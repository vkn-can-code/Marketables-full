
//approve_leave_screen.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';

import '../../models/leave_request.dart';
import '../../services/leave_stats_repository.dart';

const Color kPrimary = Color(0xFF0E2A57);
const Color kPrimaryDark = Color.fromARGB(255, 29, 73, 145);
const Color kSurface = Color(0xFFF6F7FB);

class ApproveLeaveScreen extends StatefulWidget {
  final LeaveRequest request;

  const ApproveLeaveScreen({
    super.key,
    required this.request,
  });

  @override
  State<ApproveLeaveScreen> createState() => _ApproveLeaveScreenState();
}

class _ApproveLeaveScreenState extends State<ApproveLeaveScreen> {
  bool _markPaid = true;
  bool _loading = false;

  DocumentReference<Map<String, dynamic>> _docRef() {
    return FirebaseFirestore.instance
        .collection('leaves')
        .doc(widget.request.id);
  }

  Future<void> _approve() async {
    setState(() => _loading = true);

    try {
      final r = widget.request;
      final repo = context.read<LeaveStatsRepository>();
      final category = r.category.toLowerCase();

      // 1️⃣ Update leave document
      await _docRef().set({
        'leaveStatus': 'Approved',
        'paid': _markPaid,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // 2️⃣ APPLY TO STATS (IMPORTANT PART)

      // 👉 CASUAL LEAVE
      if (category.contains('casual') || category == 'cl') {
        await repo.applyApprovedCasualLeave(
          uid: r.userId,
          fromDate: r.fromDate,
          toDate: r.toDate,
          paid: _markPaid,
          amountDays: r.amountDays,
        );
      }

      // 👉 MEDICAL / SICK LEAVE
      if (category.contains('medical') ||
          category.contains('sick') ||
          category == 'ml') {
        await repo.applyApprovedMedicalLeave(
          uid: r.userId,
          fromDate: r.fromDate,
          toDate: r.toDate,
          paid: _markPaid,
          amountDays: r.amountDays,
        );
      }

      if (!mounted) return;
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to approve leave: $e')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _reject() async {
    setState(() => _loading = true);

    try {
      await _docRef().set({
        'leaveStatus': 'Rejected',
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (!mounted) return;
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to reject leave: $e')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.request;
    final isPending = r.status.toLowerCase() == 'pending';

    final fmt = DateFormat('dd MMM yyyy');
    final dateRange =
        '${fmt.format(r.fromDate)} - ${fmt.format(r.toDate)}';

    final double days =
        r.amountDays ??
            (r.toDate.difference(r.fromDate).inDays + 1).toDouble();

    return Scaffold(
      backgroundColor: kSurface,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        title: Text(
          isPending ? 'Approve Leave' : 'Leave Details',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [kPrimary, kPrimaryDark],
            ),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _infoCard('Employee', r.userName),
          _infoCard('Category', r.category),
          _infoCard('Dates', dateRange),
          _infoCard('Days', days.toString()),

          const SizedBox(height: 16),

          if (isPending) ...[
            SwitchListTile(
              value: _markPaid,
              title: const Text('Mark as Paid'),
              activeColor: kPrimary,
              onChanged: (v) => setState(() => _markPaid = v),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: _loading ? null : _approve,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: kPrimary,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: _loading
                        ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                        : const Text(
                      'Approve',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton(
                    onPressed: _loading ? null : _reject,
                    child: const Text('Reject'),
                  ),
                ),
              ],
            ),
          ] else ...[
            const Text(
              'This leave request has already been processed.',
              style: TextStyle(color: Colors.black54),
            )
          ]
        ],
      ),
    );
  }

  Widget _infoCard(String k, String v) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            SizedBox(
              width: 110,
              child: Text(
                k,
                style: const TextStyle(color: Colors.black54),
              ),
            ),
            Expanded(
              child: Text(
                v,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

