// lib/create_announcement.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// For sending push notification to your Node backend
import 'dart:convert';
import 'package:http/http.dart' as http;

const Color kPrimary = Color(0xFF0E2A57);
const Color kPrimaryDark = Color(0xFF19345A);
const Color kSurface = Color(0xFFF6F7FB);

class CreateAnnouncementPage extends StatefulWidget {
  final String? officeId;
  const CreateAnnouncementPage({Key? key, this.officeId}) : super(key: key);

  @override
  State<CreateAnnouncementPage> createState() => _CreateAnnouncementPageState();
}

class _CreateAnnouncementPageState extends State<CreateAnnouncementPage> {
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  String? _priority;
  bool _loading = false;

  final _priorities = ["High", "Medium", "Low"];
  final FirebaseFirestore _fs = FirebaseFirestore.instance;

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  // 🔥 Send push notification to your Node.js server
  Future<void> sendPushNotification({
    required String title,
    required String body,
    required String officeId,
    required String announcementId,
  }) async {
    // ⚠️ CHANGE THIS TO YOUR ACTUAL NODE SERVER IP
    const String serverUrl = "http://10.113.16.68:5001/sendAnnouncement";

    final payload = {
      "title": title,
      "body": body,
      "officeId": officeId,
      "announcementId": announcementId,
    };

    try {
      final response = await http.post(
        Uri.parse(serverUrl),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode(payload),
      );

      print("📢 Notification Response: ${response.body}");
    } catch (err) {
      print("❌ Push notification error: $err");
    }
  }

  // ----------------------------------------------------------
  // 🔥 Publish Announcement (Writes to Firestore + Sends Push)
  // ----------------------------------------------------------
  Future<void> _publish() async {
    final title = _titleCtrl.text.trim();
    final desc = _descCtrl.text.trim();
    final priority = _priority;

    if (title.isEmpty || desc.isEmpty || priority == null) {
      _showSnack("Please fill all fields");
      return;
    }

    setState(() => _loading = true);

    try {
      final officeId =
      (widget.officeId == null || widget.officeId!.isEmpty) ? 'all' : widget.officeId!;

      // 1️⃣ Write to Firestore
      final docRef = await _fs.collection("announcements").add({
        "title": title,
        "priority": priority,
        "description": desc,
        "officeId": officeId,
        "createdAt": FieldValue.serverTimestamp(),
      });

      await docRef.update({"announcementId": docRef.id});

      // 2️⃣ Trigger PUSH NOTIFICATION
      await sendPushNotification(
        title: title,
        body: desc,
        officeId: officeId,
        announcementId: docRef.id,
      );

      if (!mounted) return;

      _showSnack("Announcement published & notification sent!");
      Navigator.pop(context, true);

    } catch (e) {
      _showSnack("Failed to publish: $e");
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  // UI Helpers -------------------------------------------------------

  Color _priorityColor(String p) {
    switch (p.toLowerCase()) {
      case 'high':
        return const Color(0xFFFFE6E6);
      case 'medium':
        return const Color(0xFFFFF8E6);
      default:
        return const Color(0xFFE8F5E9);
    }
  }

  Color _priorityTextColor(String p) {
    switch (p.toLowerCase()) {
      case 'high':
        return const Color(0xFFD32F2F);
      case 'medium':
        return const Color(0xFFF57C00);
      default:
        return const Color(0xFF2E7D32);
    }
  }

  InputDecoration _inputDec({
    required String label,
    Widget? prefix,
    String? hint,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: prefix,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: kPrimary, width: 1.2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final titlePreview = _titleCtrl.text.trim();
    final descPreview = _descCtrl.text.trim();
    final selectedPriority = _priority;

    return Scaffold(
      backgroundColor: kSurface,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.black87),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text(
          "New Announcement",
          style: TextStyle(color: kPrimary, fontWeight: FontWeight.w700),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: GestureDetector(
                onTap: _loading ? null : _publish,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [kPrimary, kPrimaryDark]),
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: [
                      BoxShadow(
                        color: kPrimaryDark.withOpacity(0.15),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      )
                    ],
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.send, color: Colors.white, size: 16),
                      const SizedBox(width: 8),
                      Text(
                        _loading ? 'Publishing...' : 'Publish',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          )
        ],
      ),

      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [

              // Header Card -------------------------------------------------
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [
                    kPrimary.withOpacity(0.08),
                    Colors.white,
                  ]),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(color: kPrimary, borderRadius: BorderRadius.circular(10)),
                      child: const Icon(Icons.announcement, color: Colors.white),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Create Announcement',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // FORM ---------------------------------------------------------
              Material(
                color: Colors.white,
                elevation: 1,
                borderRadius: BorderRadius.circular(14),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [

                      const Text("Announcement Title", style: TextStyle(fontSize: 12, color: Colors.black54)),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _titleCtrl,
                        onChanged: (_) => setState(() {}),
                        maxLength: 120,
                        decoration: _inputDec(
                          label: 'Title',
                          prefix: const Icon(Icons.title, color: kPrimary),
                          hint: "Enter title",
                        ),
                      ),
                      const SizedBox(height: 10),

                      const Text("Priority", style: TextStyle(fontSize: 12, color: Colors.black54)),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String>(
                        value: _priority,
                        hint: const Text("Select Priority"),
                        items: _priorities.map((p) {
                          return DropdownMenuItem(
                            value: p,
                            child: Row(
                              children: [
                                Container(
                                  width: 10,
                                  height: 10,
                                  decoration: BoxDecoration(
                                    color: _priorityColor(p),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(p),
                              ],
                            ),
                          );
                        }).toList(),
                        onChanged: (val) => setState(() => _priority = val),
                        decoration: _inputDec(
                          label: 'Priority',
                          prefix: const Icon(Icons.layers, color: kPrimary),
                        ),
                      ),
                      const SizedBox(height: 10),

                      const Text("Announcement", style: TextStyle(fontSize: 12, color: Colors.black54)),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _descCtrl,
                        onChanged: (_) => setState(() {}),
                        minLines: 4,
                        maxLines: 8,
                        decoration: _inputDec(
                          label: 'Description',
                          hint: "Write announcement details here",
                        ),
                      ),

                      const SizedBox(height: 14),

                      // Preview -----------------------------------------------------
                      if (titlePreview.isNotEmpty ||
                          descPreview.isNotEmpty ||
                          selectedPriority != null) ...[
                        const Text('Preview', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 8),

                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFECEFF3)),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.03),
                                blurRadius: 8,
                                offset: const Offset(0, 4),
                              )
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      titlePreview.isEmpty ? 'Untitled announcement' : titlePreview,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 15,
                                      ),
                                    ),
                                  ),
                                  if (selectedPriority != null)
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: _priorityColor(selectedPriority!),
                                        borderRadius: BorderRadius.circular(999),
                                      ),
                                      child: Text(
                                        selectedPriority!,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          color: _priorityTextColor(selectedPriority!),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              if (descPreview.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Text(descPreview, style: const TextStyle(color: Colors.black87)),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],

                      // Buttons -----------------------------------------------------
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: _loading ? null : _publish,
                              icon: const Icon(Icons.send),
                              label: Text(
                                _loading ? 'Publishing...' : 'Publish',
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                              style: ElevatedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                backgroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          OutlinedButton.icon(
                            onPressed: () {
                              _titleCtrl.clear();
                              _descCtrl.clear();
                              setState(() => _priority = null);
                            },
                            icon: const Icon(Icons.clear),
                            label: const Text('Clear'),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ],
                      ),

                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
