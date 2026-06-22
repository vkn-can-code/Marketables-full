import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../state/batch_notifier.dart';
import 'package:intl/intl.dart';

const Color kPrimary = Color(0xFF0E2A57);
const Color kPrimaryDark = Color.fromARGB(255, 29, 73, 145);
const Color kSurface = Color(0xFFF6F7FB);

class CreateBatchPage extends StatefulWidget {
  final String? officeId;
  const CreateBatchPage({Key? key, this.officeId}) : super(key: key);

  @override
  State<CreateBatchPage> createState() => _CreateBatchPageState();
}

class _CreateBatchPageState extends State<CreateBatchPage> {
  final _name = TextEditingController();
  String _type = 'Offline';
  DateTime? _start;
  DateTime? _end;
  int _sessions = 4;
  final _types = ['Offline', 'Online — Beginner', 'Online — Advanced'];

  Future<void> _pickDate(BuildContext ctx, bool isStart) async {
    final now = DateTime.now();
    final res = await showDatePicker(
      context: ctx,
      initialDate: now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 2),
    );
    if (res != null) {
      setState(() {
        if (isStart) _start = res;
        else _end = res;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final notifier = context.read<BatchNotifier>();

    return Scaffold(
      backgroundColor: kSurface,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
        title: const Text('Create New Batch', style: TextStyle(color: kPrimary, fontWeight: FontWeight.w700)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [Colors.white, kPrimary.withOpacity(0.02)]),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE8ECEF)),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 4))],
          ),
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Text('Batch Details', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            const SizedBox(height: 16),

            DropdownButtonFormField<String>(
              value: _type,
              items: _types.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
              onChanged: (v) => setState(() => _type = v ?? _type),
              decoration: _inputDecoration('Batch Type', Icons.school),
            ),
            const SizedBox(height: 12),

            TextField(controller: _name, decoration: _inputDecoration('Batch Name', Icons.edit)),
            const SizedBox(height: 12),

            Row(children: [
              Expanded(
                child: InkWell(
                  onTap: () => _pickDate(context, true),
                  child: InputDecorator(
                    decoration: _inputDecoration('Start Date', Icons.calendar_today),
                    child: Text(_start == null ? 'Select' : DateFormat('dd MMM yyyy').format(_start!)),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: InkWell(
                  onTap: () => _pickDate(context, false),
                  child: InputDecorator(
                    decoration: _inputDecoration('End Date', Icons.event),
                    child: Text(_end == null ? 'Select' : DateFormat('dd MMM yyyy').format(_end!)),
                  ),
                ),
              ),
            ]),
            const SizedBox(height: 16),

            const Text('Total Sessions', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: Colors.black54)),
            Slider(
              value: _sessions.toDouble(),
              min: 1,
              max: 52,
              divisions: 51,
              label: '$_sessions',
              activeColor: kPrimaryDark,
              onChanged: (v) => setState(() => _sessions = v.toInt()),
            ),
            Center(child: Text('$_sessions Sessions', style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.w600))),
            const SizedBox(height: 24),

            Container(
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [kPrimary, kPrimaryDark]),
                borderRadius: BorderRadius.circular(14),
                boxShadow: [BoxShadow(color: kPrimaryDark.withOpacity(0.15), blurRadius: 10)],
              ),
              child: ElevatedButton.icon(
                onPressed: () async {
                  if (_name.text.trim().isEmpty || _start == null || _end == null) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please fill required fields')));
                    return;
                  }

                  String derivedLevel;
                  if (_type == 'Online — Beginner') derivedLevel = 'Beginner';
                  else if (_type == 'Online — Advanced') derivedLevel = 'Advanced';
                  else derivedLevel = '';

                  final ok = await notifier.createBatch(
                    name: _name.text.trim(),
                    type: _type,
                    level: derivedLevel,
                    officeId: widget.officeId ?? '',
                    startDate: _start!,
                    endDate: _end!,
                    totalSessions: _sessions,
                  );

                  if (ok) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Batch created')));
                    Navigator.pop(context, true);
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: ${notifier.lastError}')));
                  }
                },
                icon: const Icon(Icons.check, color: Colors.white),
                label: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 14),
                  child: Text('Create Batch', style: TextStyle(color: Colors.white, fontSize: 16)),
                ),
                style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String label, IconData icon) => InputDecoration(
    labelText: label,
    prefixIcon: Icon(icon, color: kPrimary),
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
  );
}
