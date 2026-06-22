import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../../services/batch_repository.dart';
import '../../models/batch_model.dart';

const Color kPrimary = Color(0xFF0E2A57);
const Color kPrimaryDark = Color.fromARGB(255, 29, 73, 145);
const Color kSurface = Color(0xFFF6F7FB);

class EditSessionsPage extends StatefulWidget {
  final String batchId;
  const EditSessionsPage({Key? key, required this.batchId}) : super(key: key);

  @override
  State<EditSessionsPage> createState() => _EditSessionsPageState();
}

class _EditSessionsPageState extends State<EditSessionsPage> {
  final _repo = BatchRepository();
  BatchModel? _batch;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadBatch();
  }

  Future<void> _loadBatch() async {
    setState(() => _loading = true);
    _batch = await _repo.fetchById(widget.batchId);
    setState(() => _loading = false);
  }

  void _openAddEditSession({String? sessionId, int? sessionNumber, String? topic, DateTime? date, String? time}) {
    final numberCtrl = TextEditingController(text: sessionNumber?.toString() ?? '');
    final topicCtrl = TextEditingController(text: topic ?? '');
    DateTime? chosenDate = date;
    TimeOfDay? chosenTime = time != null ? _parseTimeOfDay(time) : null;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx2, setLocal) {
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Text(sessionId == null ? 'Add Session' : 'Edit Session'),
            content: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                TextField(controller: numberCtrl, keyboardType: TextInputType.number, decoration: _dialogDec('Session Number')),
                const SizedBox(height: 8),
                TextField(controller: topicCtrl, decoration: _dialogDec('Topic')),
                const SizedBox(height: 8),
                InkWell(
                  onTap: () async {
                    final now = DateTime.now();
                    final d = await showDatePicker(context: ctx2, initialDate: chosenDate ?? now, firstDate: DateTime(now.year - 1), lastDate: DateTime(now.year + 2));
                    if (d != null) setLocal(() => chosenDate = d);
                  },
                  child: InputDecorator(
                    decoration: _dialogDec('Session Date'),
                    child: Text(chosenDate == null ? 'Select' : DateFormat('dd MMM yyyy').format(chosenDate!)),
                  ),
                ),
                const SizedBox(height: 8),
                InkWell(
                  onTap: () async {
                    final t = await showTimePicker(context: ctx2, initialTime: chosenTime ?? TimeOfDay.now());
                    if (t != null) setLocal(() => chosenTime = t);
                  },
                  child: InputDecorator(
                    decoration: _dialogDec('Session Time'),
                    child: Text(chosenTime == null ? 'Select' : chosenTime!.format(context)),
                  ),
                ),
              ]),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: kPrimary, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                onPressed: () async {
                  final payload = {
                    'sessionNumber': int.tryParse(numberCtrl.text.trim()) ?? 1,
                    'topic': topicCtrl.text.trim(),
                    'date': chosenDate == null ? null : Timestamp.fromDate(chosenDate!),
                    'time': chosenTime == null ? null : '${chosenTime!.hour.toString().padLeft(2, '0')}:${chosenTime!.minute.toString().padLeft(2, '0')}',
                    'updatedAt': FieldValue.serverTimestamp(),
                  };
                  final id = sessionId ?? const Uuid().v4();
                  await _repo.createOrUpdateSession(widget.batchId, id, payload);
                  Navigator.pop(ctx);
                },
                child: const Text('Save', style: TextStyle(color: Colors.white)),
              ),
            ],
          );
        },
      ),
    );
  }

  TimeOfDay? _parseTimeOfDay(String s) {
    try {
      final parts = s.split(':');
      return TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    if (_batch == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Edit Sessions')),
        body: const Center(child: Text('Batch not found')),
      );
    }

    return Scaffold(
      backgroundColor: kSurface,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
        title: Text('Edit Sessions - ${_batch!.name}', style: const TextStyle(color: kPrimary, fontWeight: FontWeight.w700)),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Add Session'),
        onPressed: () => _openAddEditSession(),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [Colors.white, kPrimary.withOpacity(0.02)]),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE8ECEF)),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 4))],
              ),
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(colors: [kPrimary, kPrimaryDark]),
                    ),
                    child: const Icon(Icons.book, color: Colors.white),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(_batch!.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                      Text('${DateFormat('dd MMM yyyy').format(_batch!.startDate)} – ${DateFormat('dd MMM yyyy').format(_batch!.endDate)}',
                          style: const TextStyle(color: Colors.black54)),
                      Text('Sessions: ${_batch!.totalSessions} • ${_batch!.type}', style: const TextStyle(color: Colors.black54)),
                    ]),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<List<QueryDocumentSnapshot<Map<String, dynamic>>>>(
              stream: _repo.streamSessions(widget.batchId),
              builder: (ctx, snap) {
                if (snap.hasError) return Center(child: Text('Error: ${snap.error}'));
                if (!snap.hasData) return const Center(child: CircularProgressIndicator());
                final docs = snap.data!;
                if (docs.isEmpty) return const Center(child: Text('No sessions yet. Tap + to add.'));

                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: docs.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (ctx, i) {
                    final data = docs[i].data();
                    final id = docs[i].id;
                    final num = data['sessionNumber'] ?? (i + 1);
                    final topic = (data['topic'] ?? '').toString();
                    final ts = data['date'] as Timestamp?;
                    final dateStr = ts == null ? '—' : DateFormat('dd MMM yyyy').format(ts.toDate());
                    final timeStr = (data['time'] ?? '').toString();

                    return Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFE8ECEF)),
                        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 6, offset: const Offset(0, 4))],
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        leading: CircleAvatar(
                          backgroundColor: kPrimary.withOpacity(0.1),
                          child: Text(num.toString(), style: const TextStyle(color: kPrimary, fontWeight: FontWeight.bold)),
                        ),
                        title: Text(topic.isEmpty ? 'Session $num' : topic,
                            style: const TextStyle(fontWeight: FontWeight.w700, color: Colors.black87)),
                        subtitle: Text('$dateStr • ${timeStr.isEmpty ? 'Time not set' : timeStr}',
                            style: const TextStyle(color: Colors.black54)),
                        trailing: PopupMenuButton<String>(
                          onSelected: (v) async {
                            if (v == 'edit') {
                              final dt = ts?.toDate();
                              _openAddEditSession(sessionId: id, sessionNumber: num is int ? num : (i + 1), topic: topic, date: dt, time: timeStr.isEmpty ? null : timeStr);
                            } else if (v == 'delete') {
                              final ok = await showDialog<bool>(
                                context: context,
                                builder: (_) => AlertDialog(
                                  title: const Text('Delete session?'),
                                  content: Text('Delete session $num?'),
                                  actions: [
                                    TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                                    TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete', style: TextStyle(color: Colors.red))),
                                  ],
                                ),
                              ) ?? false;
                              if (ok) await _repo.deleteSession(widget.batchId, id);
                            }
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(value: 'edit', child: Text('Edit')),
                            PopupMenuItem(value: 'delete', child: Text('Delete', style: TextStyle(color: Colors.red))),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _dialogDec(String label) => InputDecoration(
    labelText: label,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
  );
}
