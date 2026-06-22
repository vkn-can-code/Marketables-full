// lib/pages/current_batches_page.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:workwise/pages/admin/edit_sessions_page.dart';
import '../../state/batch_notifier.dart';
import '../../models/batch_model.dart';
import '../../services/batch_repository.dart';
import 'package:intl/intl.dart';
import '../admin/create_batch_page.dart';

const Color kPrimary = Color(0xFF0E2A57);
const Color kPrimaryDark = Color.fromARGB(255, 29, 73, 145);
const Color kSurface = Color(0xFFF6F7FB);

class CurrentBatchesPage extends StatefulWidget {
  final String? officeId;
  const CurrentBatchesPage({Key? key, this.officeId}) : super(key: key);

  @override
  State<CurrentBatchesPage> createState() => _CurrentBatchesPageState();
}

class _CurrentBatchesPageState extends State<CurrentBatchesPage> {
  String _searchQuery = '';

  DateTime _toDateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  @override
  Widget build(BuildContext context) {
    final repo = context.read<BatchRepository>();
    final notifier = context.read<BatchNotifier>();

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: kSurface,
        appBar: AppBar(
          title: const Text(
            'Batches',
            style: TextStyle(
              color: kPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          backgroundColor: Colors.white,
          foregroundColor: Colors.black,
          elevation: 0,
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(60), // more vertical breathing room
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                height: 50, // bigger so the indicator can expand properly
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [kPrimary, kPrimaryDark],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: TabBar(
                  indicatorSize: TabBarIndicatorSize.tab, // makes pill cover entire tab
                  indicator: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  labelColor: Colors.white,
                  unselectedLabelColor: Colors.white70,
                  labelStyle: const TextStyle(fontWeight: FontWeight.w600),
                  tabs: const [
                    Tab(text: 'Current'),
                    Tab(text: 'Completed'),
                  ],
                ),
              ),
            ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: Colors.white,
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => CreateBatchPage(officeId: widget.officeId),
              ),
            );
          },
          icon: const Icon(Icons.add),
          label: const Text('Create'),
        ),
        body: StreamBuilder<List<BatchModel>>(
          stream: repo.streamAll(officeId: widget.officeId),
          builder: (ctx, snap) {
            if (snap.hasError) {
              return Center(child: Text('Error: ${snap.error}'));
            }
            if (!snap.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final list = snap.data!;
            final now = DateTime.now();
            final today = DateTime(now.year, now.month, now.day);

            final current = <BatchModel>[];
            final completed = <BatchModel>[];

            for (final b in list) {
              final endOnly = _toDateOnly(b.endDate);
              if (endOnly.isBefore(today)) {
                completed.add(b);
              } else {
                current.add(b);
              }
            }

            current.sort((a, b) => a.startDate.compareTo(b.startDate));
            completed.sort((a, b) => b.endDate.compareTo(a.endDate));

            // Filter by search query
            final filteredCurrent = current
                .where((b) =>
            b.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                b.type.toLowerCase().contains(_searchQuery.toLowerCase()))
                .toList();

            final filteredCompleted = completed
                .where((b) =>
            b.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                b.type.toLowerCase().contains(_searchQuery.toLowerCase()))
                .toList();

            return TabBarView(
              children: [
                _buildListView(context, filteredCurrent, notifier,
                    showEmptyMessage: 'No current batches.'),
                _buildListView(context, filteredCompleted, notifier,
                    showEmptyMessage: 'No completed batches.'),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildListView(BuildContext context, List<BatchModel> list,
      BatchNotifier notifier,
      {String? showEmptyMessage}) {
    return Column(
      children: [
        // 🔍 Search bar
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
          child: TextField(
            decoration: InputDecoration(
              hintText: 'Search batches...',
              prefixIcon: const Icon(Icons.search, color: kPrimary),
              filled: true,
              fillColor: Colors.white,
              contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
            onChanged: (val) {
              setState(() => _searchQuery = val);
            },
          ),
        ),

        Expanded(
          child: list.isEmpty
              ? _emptyState(context,
              message: showEmptyMessage ?? 'No batches found.')
              : ListView.separated(
            padding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemCount: list.length,
            itemBuilder: (ctx, idx) {
              final b = list[idx];
              return Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border:
                  Border.all(color: const Color(0xFFE8ECEF), width: 1),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 6,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 12),
                  leading: CircleAvatar(
                    backgroundColor: kPrimary,
                    child: Text(
                      b.name.characters.first.toUpperCase(),
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                  title: Text(
                    b.name,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: Colors.black87),
                  ),
                  subtitle: Text(
                    '${DateFormat('dd MMM yyyy').format(b.startDate)} — ${DateFormat('dd MMM yyyy').format(b.endDate)}\n'
                        'Sessions: ${b.totalSessions} • ${b.type}',
                    style:
                    const TextStyle(color: Colors.black54, height: 1.4),
                  ),
                  trailing: PopupMenuButton<String>(
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                    onSelected: (v) async {
                      if (v == 'delete') {
                        final ok = await showDialog<bool>(
                          context: context,
                          builder: (d) => AlertDialog(
                            title: const Text('Delete Batch?'),
                            content: Text(
                                'Delete "${b.name}"? This will remove batch data.'),
                            actions: [
                              TextButton(
                                  onPressed: () =>
                                      Navigator.pop(d, false),
                                  child: const Text('Cancel')),
                              TextButton(
                                onPressed: () =>
                                    Navigator.pop(d, true),
                                child: const Text('Delete',
                                    style: TextStyle(
                                        color: Colors.red)),
                              ),
                            ],
                          ),
                        ) ??
                            false;

                        if (ok) {
                          await notifier.deleteBatch(b.id);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                  content: Text('Deleted ${b.name}')),
                            );
                          }
                        }
                      } else if (v == 'view') {
                        Navigator.of(context).push(MaterialPageRoute(
                            builder: (_) =>
                                EditSessionsPage(batchId: b.id)));
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                          value: 'view',
                          child: Text('View / Edit Sessions')),
                      PopupMenuItem(
                          value: 'delete',
                          child: Text('Delete',
                              style: TextStyle(color: Colors.red))),
                    ],
                  ),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => EditSessionsPage(batchId: b.id))),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _emptyState(BuildContext context, {String? message}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.school, size: 96, color: Colors.black12),
            const SizedBox(height: 18),
            Text(
              message ?? 'No batches found.',
              style:
              const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            const Text(
              "You haven't created any batches yet. Tap below to create your first batch.",
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.black54),
            ),
            const SizedBox(height: 18),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) =>
                            CreateBatchPage(officeId: widget.officeId)));
              },
              icon: const Icon(Icons.add),
              label: const Text('Create Batch'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                padding:
                const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
