import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import 'package:mobile_flutter/providers/app_state.dart';
import 'package:mobile_flutter/models/course_model.dart';
import 'package:mobile_flutter/main.dart'; // for colors
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class CoursesScreen extends StatefulWidget {
  @override
  _CoursesScreenState createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isSearching = false;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  
  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appBackground,
      appBar: AppBar(
        backgroundColor: appSurface,
        elevation: 0,
        title: _isSearching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'Search courses...',
                  border: InputBorder.none,
                ),
                onChanged: (val) {
                  setState(() {
                    _searchQuery = val;
                  });
                },
              )
            : const Text('Courses', style: TextStyle(color: appText, fontWeight: FontWeight.bold, fontSize: 24)),
        actions: [
          IconButton(
            icon: Icon(_isSearching ? Icons.close : Icons.search, color: appText, size: 28),
            onPressed: () {
              setState(() {
                if (_isSearching) {
                  _isSearching = false;
                  _searchQuery = '';
                  _searchController.clear();
                } else {
                  _isSearching = true;
                }
              });
            },
          ),
          const SizedBox(width: 16),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
            child: Container(
              decoration: BoxDecoration(
                color: appBackground,
                borderRadius: BorderRadius.circular(12),
              ),
              child: TabBar(
                controller: _tabController,
                indicator: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: appSurface,
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 4, spreadRadius: 1),
                  ]
                ),
                labelColor: appPrimary,
                labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                unselectedLabelColor: appText.withOpacity(0.5),
                indicatorSize: TabBarIndicatorSize.tab,
                tabs: const [
                  Tab(text: 'Learning Modules'),
                  Tab(text: 'My Learning'),
                ],
              ),
            ),
          ),
        ),
      ),
      body: Consumer<AppState>(
        builder: (context, appState, child) {
          if (appState.isLoadingPrograms) {
            return const Center(child: CircularProgressIndicator(color: appPrimary));
          }
          
          final programs = appState.programs;
          final filteredPrograms = _searchQuery.isEmpty 
              ? programs 
              : programs.where((p) => p.title.toLowerCase().contains(_searchQuery.toLowerCase()) || p.monthName.toLowerCase().contains(_searchQuery.toLowerCase())).toList();

          return TabBarView(
            controller: _tabController,
            children: [
              _buildLearningModulesTab(appState, filteredPrograms),
              _buildMyLearningTab(filteredPrograms),
            ],
          );
        },
      ),
    );
  }

  Widget _buildLearningModulesTab(AppState appState, List<Program> programs) {
    if (programs.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.video_library_outlined, size: 64, color: appText.withOpacity(0.2)),
            const SizedBox(height: 16),
            const Text('No Programs Available', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: appText)),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 120), // Padding for nav bar
      physics: const BouncingScrollPhysics(),
      itemCount: programs.length,
      itemBuilder: (context, index) {
        final program = programs[index];
        return _buildProgramAccordion(appState, program);
      },
    );
  }

  Widget _buildProgramAccordion(AppState appState, Program program) {
    // If modules aren't loaded and this panel expands, we need to fetch them.
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey[200]!),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          onExpansionChanged: (expanded) {
            if (expanded && (program.modules == null || program.modules!.isEmpty)) {
              appState.fetchProgramTimeline(program.id);
            }
          },
          tilePadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          backgroundColor: appAccent.withOpacity(0.5),
          collapsedBackgroundColor: appSurface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          collapsedShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          leading: Icon(
            program.isLocked ? Icons.folder_open : Icons.folder,
            color: program.isLocked ? appText.withOpacity(0.5) : appPrimary,
            size: 28,
          ),
          title: Text(
            program.monthName,
            style: TextStyle(
              fontSize: 16, 
              fontWeight: FontWeight.bold,
              color: program.isLocked ? appText.withOpacity(0.5) : appPrimary,
            ),
          ),
          subtitle: Text(
            '${program.totalVideos} Videos',
            style: TextStyle(
              fontSize: 12,
              color: program.isLocked ? appText.withOpacity(0.4) : appText.withOpacity(0.6),
            ),
          ),
          children: [
            if (program.isLocked)
              Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  children: [
                    const Icon(Icons.lock_outline, size: 40, color: Colors.grey),
                    const SizedBox(height: 12),
                    const Text('This program is locked.', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    const Text('Purchase access to unlock all modules.', style: TextStyle(fontSize: 12, color: Colors.grey)),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: appPrimary,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      onPressed: () async {
                        final storage = const FlutterSecureStorage();
                        final token = await storage.read(key: 'jwt_token') ?? '';
                        final url = kIsWeb ? 'http://127.0.0.1:5173/checkout/${program.id}?token=$token' : 'https://themarketablestore.com/checkout/${program.id}?token=$token';
                        launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
                      },
                      child: const Text('Unlock Access', style: TextStyle(color: appSurface)),
                    )
                  ],
                ),
              )
            else if (program.modules == null)
              const Padding(
                padding: EdgeInsets.all(32.0),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (program.modules!.isEmpty)
              const Padding(
                padding: EdgeInsets.all(20.0),
                child: Text('No modules available yet.', style: TextStyle(color: Colors.grey)),
              )
            else
              ...program.modules!.map((module) => _buildModuleItem(module)).toList(),
          ],
        ),
      ),
    );
  }

  Widget _buildModuleItem(CourseModule module) {
    return Container(
      decoration: BoxDecoration(
        color: appSurface,
        border: Border(top: BorderSide(color: Colors.grey[200]!)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
        leading: Icon(Icons.folder_outlined, color: appText.withOpacity(0.5)),
        title: Text(module.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        subtitle: Text('${module.videos.length} Videos', style: TextStyle(fontSize: 12, color: appText.withOpacity(0.5))),
        trailing: Icon(Icons.keyboard_arrow_down, color: appText.withOpacity(0.5)),
        onTap: () {
           // Navigate to a specific module screen or expand videos if needed
           if (module.videos.isNotEmpty) {
             context.push('/video', extra: {'video': module.videos.first, 'module': module});
           }
        },
      ),
    );
  }

  Widget _buildMyLearningTab(List<Program> programs) {
    final unlockedPrograms = programs.where((p) => !p.isLocked).toList();
    
    if (unlockedPrograms.isEmpty) {
      return const Center(child: Text('You have not unlocked any programs yet.', style: TextStyle(color: Colors.grey)));
    }
    
    return ListView.builder(
      padding: const EdgeInsets.all(24),
      itemCount: unlockedPrograms.length,
      itemBuilder: (context, index) {
        final program = unlockedPrograms[index];
        return Card(
          elevation: 0,
          margin: const EdgeInsets.only(bottom: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: Colors.grey[200]!),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: appPrimary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.school, color: appPrimary, size: 32),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(program.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      const SizedBox(height: 4),
                      Text('${program.progressPercentage}% Completed', style: TextStyle(color: appText.withOpacity(0.6), fontSize: 12)),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                        value: program.progressPercentage / 100.0,
                        backgroundColor: Colors.grey[200],
                        valueColor: const AlwaysStoppedAnimation<Color>(appPrimary),
                        minHeight: 4,
                      ),
                    ],
                  ),
                )
              ],
            ),
          ),
        );
      },
    );
  }
}
