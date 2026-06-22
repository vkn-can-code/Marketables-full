import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/office_repository.dart';

const Color kPrimary = Color(0xFF0E2A57);
const Color kPrimaryDark = Color(0xFF19345A);
const Color kSurface = Color(0xFFF6F7FB);

class OfficeCreatePage extends StatefulWidget {
  const OfficeCreatePage({Key? key}) : super(key: key);

  @override
  State<OfficeCreatePage> createState() => _OfficeCreatePageState();
}

class _OfficeCreatePageState extends State<OfficeCreatePage> {
  final _formKey = GlobalKey<FormState>();

  final _nameCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _managerCtrl = TextEditingController();
  final _managerMailCtrl = TextEditingController();
  final _officeIdCtrl = TextEditingController();

  final OfficeRepository _repo = OfficeRepository();
  bool _loading = false;
  final List<String> _selectedUserIds = [];

  @override
  void dispose() {
    _nameCtrl.dispose();
    _addressCtrl.dispose();
    _managerCtrl.dispose();
    _managerMailCtrl.dispose();
    _officeIdCtrl.dispose();
    super.dispose();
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

  Future<void> _createOffice() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);

    var name = _nameCtrl.text.trim();
    final addr = _addressCtrl.text.trim();
    final mgr = _managerCtrl.text.trim();
    final mgrMail = _managerMailCtrl.text.trim();
    var officeIdValue = _officeIdCtrl.text.trim();

    if (officeIdValue.isEmpty) {
      officeIdValue = name
          .toLowerCase()
          .replaceAll(RegExp(r'[^a-z0-9]'), '-')
          .replaceAll(RegExp(r'\-+'), '-');

      if (officeIdValue.length > 20) {
        officeIdValue = officeIdValue.substring(0, 20);
      }
    }

    try {
      await _repo.createOffice(
        name: name,
        address: addr,
        manager: mgr,
        managerMail: mgrMail,
        officeId: officeIdValue,
      );

      if (_selectedUserIds.isNotEmpty) {
        await _repo.assignUsersToOffice(
          userIds: _selectedUserIds,
          officeIdValue: officeIdValue,
        );
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Office created')),
      );

      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kSurface,

      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Create Office',
          style: TextStyle(
            color: kPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.black87),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ),

      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [

              /// 🔷 HEADER CARD
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [kPrimary.withOpacity(0.08), Colors.white],
                  ),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: kPrimary,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.business, color: Colors.white),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'New Office',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              /// 🧾 FORM CARD
              Material(
                color: Colors.white,
                elevation: 1,
                borderRadius: BorderRadius.circular(14),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      children: [

                        TextFormField(
                          controller: _nameCtrl,
                          validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Enter name' : null,
                          decoration: _inputDec(
                            label: 'Office Name',
                            prefix: const Icon(Icons.business, color: kPrimary),
                          ),
                        ),

                        const SizedBox(height: 12),

                        TextFormField(
                          controller: _addressCtrl,
                          maxLines: 2,
                          decoration: _inputDec(
                            label: 'Address',
                            prefix: const Icon(Icons.location_on, color: kPrimary),
                          ),
                        ),

                        const SizedBox(height: 12),

                        TextFormField(
                          controller: _managerCtrl,
                          decoration: _inputDec(
                            label: 'Manager Name',
                            prefix: const Icon(Icons.person, color: kPrimary),
                          ),
                        ),

                        const SizedBox(height: 12),

                        TextFormField(
                          controller: _managerMailCtrl,
                          decoration: _inputDec(
                            label: 'Manager Email',
                            prefix: const Icon(Icons.email, color: kPrimary),
                          ),
                        ),

                        const SizedBox(height: 12),

                        TextFormField(
                          controller: _officeIdCtrl,
                          decoration: _inputDec(
                            label: 'Office ID (optional)',
                            hint: 'auto-generated if empty',
                            prefix: const Icon(Icons.tag, color: kPrimary),
                          ),
                        ),

                        const SizedBox(height: 18),

                        /// 🚀 CREATE BUTTON
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _loading ? null : _createOffice,
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              backgroundColor: kPrimary,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: _loading
                                ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                                : const Text(
                              'Create Office',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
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