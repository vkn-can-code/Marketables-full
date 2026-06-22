import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/office_repository.dart';

const Color kPrimary = Color(0xFF0E2A57);
const Color kPrimaryDark = Color(0xFF19345A);
const Color kSurface = Color(0xFFF6F7FB);

class OfficeDetailPage extends StatelessWidget {
  final QueryDocumentSnapshot<Map<String, dynamic>> doc;
  final OfficeRepository _repo = OfficeRepository();

  OfficeDetailPage({super.key, required this.doc});

  @override
  Widget build(BuildContext context) {
    final data = doc.data();

    return Scaffold(
      backgroundColor: kSurface,

      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Text(
          data['name'] ?? 'Office',
          style: const TextStyle(
            color: kPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete, color: Colors.red),
            onPressed: () => _confirmDelete(context),
          ),
        ],
      ),

      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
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
                  Expanded(
                    child: Text(
                      data['name'] ?? '',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            /// 🧾 DETAILS CARD
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFECEFF3)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                children: [

                  _infoTile(Icons.badge, "Office ID", data['officeId']),
                  _divider(),

                  _infoTile(Icons.location_on, "Address", data['address']),
                  _divider(),

                  _infoTile(Icons.person, "Manager", data['manager']),
                  _divider(),

                  _infoTile(Icons.email, "Manager Email", data['managerMail']),
                ],
              ),
            ),

            const SizedBox(height: 20),

            /// ✏️ EDIT BUTTON
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => _showEditDialog(context),
                icon: const Icon(Icons.edit),
                label: const Text(
                  'Edit Office',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: kPrimary,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),

          ], // ✅ THIS closes Column children
        ),
      ),
    );
  }

  /// 🔹 reusable info row
  Widget _infoTile(IconData icon, String title, String? value) {
    return Row(
      children: [
        Icon(icon, size: 18, color: kPrimary),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: const TextStyle(
                      fontSize: 12, color: Colors.black54)),
              const SizedBox(height: 2),
              Text(
                value ?? '-',
                style: const TextStyle(
                    fontWeight: FontWeight.w600, fontSize: 14),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _divider() => const Padding(
    padding: EdgeInsets.symmetric(vertical: 10),
    child: Divider(height: 1),
  );

  /// ✅ DELETE (clean UX)
  void _confirmDelete(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Office'),
        content: const Text('Are you sure?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(dialogContext).pop();
              await _repo.deleteOffice(doc.id);

              if (context.mounted) {
                Navigator.of(context).pop();

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Office deleted')),
                );
              }
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  /// ✏️ EDIT (same logic, cleaner UI)
  void _showEditDialog(BuildContext context) {
    final data = doc.data();

    final nameCtrl = TextEditingController(text: data['name']);
    final addrCtrl = TextEditingController(text: data['address']);
    final officeIdCtrl = TextEditingController(text: data['officeId']);
    final managerCtrl = TextEditingController(text: data['manager']);
    final managerMailCtrl = TextEditingController(text: data['managerMail']);

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Edit Office'),
        content: SingleChildScrollView(
          child: Column(
            children: [
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Name')),
              TextField(controller: addrCtrl, decoration: const InputDecoration(labelText: 'Address')),
              TextField(controller: officeIdCtrl, decoration: const InputDecoration(labelText: 'Office ID')),
              TextField(controller: managerCtrl, decoration: const InputDecoration(labelText: 'Manager')),
              TextField(controller: managerMailCtrl, decoration: const InputDecoration(labelText: 'Manager Mail')),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              await _repo.updateOffice(
                docId: doc.id,
                name: nameCtrl.text.trim(),
                address: addrCtrl.text.trim(),
                officeId: officeIdCtrl.text.trim(),
                manager: managerCtrl.text.trim(),
                managerMail: managerMailCtrl.text.trim(),
              );

              Navigator.of(dialogContext).pop();

              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Office updated')),
                );
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}