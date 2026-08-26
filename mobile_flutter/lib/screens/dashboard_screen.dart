import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:mobile_flutter/providers/app_state.dart';
import 'package:mobile_flutter/main.dart'; // for colors
import 'package:flutter/rendering.dart';
import 'package:mobile_flutter/models/course_model.dart';
import 'package:google_nav_bar/google_nav_bar.dart';

import 'package:mobile_flutter/screens/courses_screen.dart';
import 'package:mobile_flutter/screens/analytics_screen.dart';
import 'package:mobile_flutter/screens/profile_screen.dart';
import 'package:mobile_flutter/screens/my_learning_screen.dart';

class DashboardScreen extends StatefulWidget {
  @override
  _DashboardScreenState createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final ScrollController _scrollController = ScrollController();
  bool _isNavBarVisible = true;
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(() {
      if (_scrollController.position.userScrollDirection == ScrollDirection.reverse) {
        if (_isNavBarVisible) setState(() => _isNavBarVisible = false);
      } else if (_scrollController.position.userScrollDirection == ScrollDirection.forward) {
        if (!_isNavBarVisible) setState(() => _isNavBarVisible = true);
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<AppState>(context, listen: false).fetchPrograms();
      Provider.of<AppState>(context, listen: false).fetchUserAnalytics();
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _selectedIndex == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        setState(() => _selectedIndex = 0);
      },
      child: Scaffold(
        backgroundColor: appBackground,
        body: Stack(
          children: [
            IndexedStack(
              index: _selectedIndex,
              children: [
                _buildHomeContent(),
                CoursesScreen(),
                MyLearningScreen(),
                ProfileDashboardScreen(),
              ],
            ),
            AnimatedPositioned(
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOutCubic,
              bottom: _isNavBarVisible ? 16 : -100,
              left: 16,
              right: 16,
              child: _buildFloatingNavBar(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHomeContent() {
    return Consumer<AppState>(
      builder: (context, appState, child) {
        if (appState.isLoadingPrograms || appState.isLoadingAnalytics) {
          return const Center(child: CircularProgressIndicator(color: appPrimary));
        }

        final programs = appState.programs;
        final unlockedPrograms = programs.where((p) => !p.isLocked).toList();
        final currentProgram = unlockedPrograms.isNotEmpty ? unlockedPrograms.last : null;
        
        final user = appState.profileData;
        final firstName = user?['fullName']?.split(' ')?[0] ?? 'Student';

        return CustomScrollView(
          controller: _scrollController,
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverAppBar(
              backgroundColor: appSurface,
              pinned: true,
              elevation: 0,
              expandedHeight: 80,
              flexibleSpace: FlexibleSpaceBar(
                titlePadding: const EdgeInsets.only(left: 24, bottom: 16, right: 24),
                title: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Good Morning', style: TextStyle(fontSize: 10, color: appText.withOpacity(0.6), fontWeight: FontWeight.normal)),
                        Text('$firstName 👋', style: const TextStyle(fontSize: 18, color: appText, fontWeight: FontWeight.bold)),
                      ],
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: Icon(Icons.notifications_none, color: appText, size: 24),
                          onPressed: () {
                            context.push('/notifications');
                          },
                        ),
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: () => setState(() => _selectedIndex = 3),
                          child: CircleAvatar(
                            radius: 18,
                            backgroundColor: appPrimary.withOpacity(0.15),
                            child: Icon(Icons.person, color: appPrimary, size: 20),
                          ),
                        )
                      ],
                    )
                  ],
                ),
              ),
            ),
            
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Continue Learning Card
                    if (currentProgram != null)
                      _buildContinueLearningCard(currentProgram)
                    else
                      _buildEmptyState(),
                      
                    const SizedBox(height: 32),
                    
                    // Monthly Learning Path
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Monthly Learning Path', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: appText)),
                        GestureDetector(
                          onTap: () => setState(() => _selectedIndex = 1),
                          child: Text('View All', style: TextStyle(fontSize: 12, color: appPrimary, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _buildMonthlyLearningPath(programs),
                    
                    const SizedBox(height: 32),
                    
                    // Recently Added
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Recently Added', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: appText)),
                        GestureDetector(
                          onTap: () => setState(() => _selectedIndex = 1),
                          child: Text('View All', style: TextStyle(fontSize: 12, color: appPrimary, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _buildRecentlyAdded(programs),
                    
                    const SizedBox(height: 32),
                    
                    // Continue Watching
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Continue Watching', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: appText)),
                        GestureDetector(
                          onTap: () => setState(() => _selectedIndex = 1),
                          child: Text('View All', style: TextStyle(fontSize: 12, color: appPrimary, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _buildContinueWatching(programs),
                    
                    const SizedBox(height: 32),
                    
                    // Quick Stats
                    const Text('Quick Stats', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: appText)),
                    const SizedBox(height: 16),
                    _buildQuickStats(appState),
                    
                    const SizedBox(height: 100), // padding for nav bar
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildContinueLearningCard(Program program) {
    return Container(
      decoration: BoxDecoration(
        color: appAccent,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: appPrimary.withOpacity(0.1)),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Continue Learning', style: TextStyle(fontSize: 12, color: appText.withOpacity(0.6))),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  program.title,
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: appText),
                ),
              ),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: appSurface, borderRadius: BorderRadius.circular(8)),
                child: Icon(Icons.book, color: appPrimary, size: 20),
              )
            ],
          ),
          const SizedBox(height: 8),
          Text('${program.totalVideos} Videos  •  ${program.completedVideos} Completed', style: TextStyle(fontSize: 12, color: appText.withOpacity(0.6))),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: program.progressPercentage / 100.0,
                    minHeight: 6,
                    backgroundColor: Colors.grey[300],
                    valueColor: const AlwaysStoppedAnimation<Color>(appPrimary),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text('${program.progressPercentage}%', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: appText)),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0A1C40), // Dark Navy
                foregroundColor: appSurface,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () => setState(() => _selectedIndex = 1), // Navigate to courses
              icon: const Icon(Icons.play_arrow_rounded, size: 20),
              label: const Text('Continue Learning', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildMonthlyLearningPath(List<Program> programs) {
    if (programs.isEmpty) return const SizedBox();
    
    return SizedBox(
      height: 100,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: programs.length,
        itemBuilder: (context, index) {
          final p = programs[index];
          final isActive = !p.isLocked; // Simplified active state based on unlocked
          
          return GestureDetector(
            onTap: () => setState(() => _selectedIndex = 1),
            child: Container(
              width: 80,
              margin: const EdgeInsets.only(right: 12),
              decoration: BoxDecoration(
                color: isActive ? const Color(0xFF0A1C40) : appSurface, // Dark Navy if active
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: isActive ? Colors.transparent : Colors.grey[300]!),
                boxShadow: isActive ? [BoxShadow(color: const Color(0xFF0A1C40).withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 4))] : [],
              ),
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(p.monthName.substring(0, 3), style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: isActive ? appSurface : appText)),
                  Text('${p.totalVideos} Videos', style: TextStyle(fontSize: 10, color: isActive ? appSurface.withOpacity(0.7) : appText.withOpacity(0.5))),
                  Text('${p.progressPercentage}%', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isActive ? appSurface : appText)),
                  Container(
                    height: 4,
                    width: 24,
                    decoration: BoxDecoration(
                      color: isActive ? appSurface : appPrimary,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  )
                ],
              ),
            ),
          );
        },
      ),
    );
  }
  
  Widget _buildRecentlyAdded(List<Program> programs) {
    if (programs.isEmpty) {
      return const Center(child: Text('No programs available', style: TextStyle(color: Colors.grey)));
    }
    
    // Take the latest 3 programs
    final items = programs.take(3).toList();
    
    return Column(
      children: items.map((p) => Padding(
        padding: const EdgeInsets.only(bottom: 12.0),
        child: GestureDetector(
          onTap: () => setState(() => _selectedIndex = 1),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: appSurface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey[200]!),
            ),
            child: Row(
              children: [
                Container(
                  width: 70,
                  height: 50,
                  decoration: BoxDecoration(
                    color: Colors.blueGrey,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.play_circle_outline, color: appSurface, size: 24),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      const SizedBox(height: 4),
                      Text('${p.totalVideos} Videos', style: TextStyle(fontSize: 12, color: appText.withOpacity(0.5))),
                    ],
                  ),
                ),
                if (!p.isLocked)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text('Unlocked', style: TextStyle(color: Colors.green, fontSize: 10, fontWeight: FontWeight.bold)),
                  )
              ],
            ),
          ),
        ),
      )).toList(),
    );
  }
  
  Widget _buildContinueWatching(List<Program> programs) {
    final activePrograms = programs.where((p) => p.progressPercentage > 0).toList();
    if (activePrograms.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: appSurface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey[200]!),
        ),
        child: const Center(child: Text('No active programs yet', style: TextStyle(color: Colors.grey))),
      );
    }
    
    final p = activePrograms.first;
    
    return GestureDetector(
      onTap: () => setState(() => _selectedIndex = 1),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: appSurface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey[200]!),
        ),
        child: Row(
          children: [
            Container(
              width: 100,
              height: 60,
              decoration: BoxDecoration(
                color: Colors.blueGrey[700],
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Center(child: Icon(Icons.play_circle_fill, color: appSurface, size: 32)),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(p.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  const SizedBox(height: 2),
                  Text('Continue your progress', style: TextStyle(fontSize: 12, color: appText.withOpacity(0.5))),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Text('${p.completedVideos}/${p.totalVideos} Videos', style: TextStyle(fontSize: 10, color: appText.withOpacity(0.5))),
                      const SizedBox(width: 8),
                      Container(width: 4, height: 4, decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.grey)),
                      const SizedBox(width: 8),
                      Text('${p.progressPercentage}% Completed', style: const TextStyle(fontSize: 10, color: appPrimary, fontWeight: FontWeight.bold)),
                    ],
                  )
                ],
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildQuickStats(AppState appState) {
    final analytics = appState.analyticsData ?? {};
    final videoProgress = analytics['videoProgress'] ?? {};
    final completedVideos = videoProgress['watched'] ?? 0;
    final streak = videoProgress['streak'] ?? 0;
    final certificates = videoProgress['certificates'] ?? 0;
    
    final monthlyScreenTimeSec = analytics['monthlyScreenTimeSec'] ?? 0;
    final hoursLearned = (monthlyScreenTimeSec / 3600.0).toStringAsFixed(1);
    
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      childAspectRatio: 2.2,
      children: [
        _buildStatCard('Videos Completed', completedVideos.toString(), Icons.check_circle_outline, Colors.blue),
        _buildStatCard('Hours (This Month)', hoursLearned, Icons.pie_chart_outline, Colors.teal),
        _buildStatCard('Current Streak', '$streak Days', Icons.local_fire_department, Colors.orange),
        _buildStatCard('Certificates Earned', certificates.toString(), Icons.shield_outlined, appPrimary),
      ],
    );
  }
  
  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: appSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(title, style: TextStyle(fontSize: 9, color: appText.withOpacity(0.5))),
                const SizedBox(height: 2),
                Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: appText)),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [const Color(0xFF0A1C40), appPrimary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: appPrimary.withOpacity(0.3), blurRadius: 15, offset: const Offset(0, 8))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.workspace_premium, color: Colors.amber, size: 32),
              const SizedBox(width: 12),
              const Text('Unlock Premium', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            'Get access to all courses, daily analysis, and exclusive trading setups.',
            style: TextStyle(fontSize: 14, color: Colors.white70, height: 1.5),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: appPrimary,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () => setState(() => _selectedIndex = 1), // Go to Courses to see locked courses
              child: const Text('View Plans', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildFloatingNavBar(BuildContext context) {
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: appSurface,
          borderRadius: BorderRadius.circular(40),
          border: Border.all(color: Colors.grey[200]!),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 20,
              spreadRadius: 2,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: GNav(
          gap: 8,
          activeColor: appPrimary,
          iconSize: 24,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          tabBackgroundColor: appPrimary.withOpacity(0.1),
          color: appText.withOpacity(0.5),
          tabs: const [
            GButton(icon: Icons.home_filled, text: 'Home'),
            GButton(icon: Icons.school_outlined, text: 'Courses'),
            GButton(icon: Icons.bookmark_outline, text: 'My Learning'),
            GButton(icon: Icons.person_outline, text: 'Profile'),
          ],
          selectedIndex: _selectedIndex,
          onTabChange: (index) {
            setState(() {
              _selectedIndex = index;
            });
          },
        ),
      ),
    );
  }
}
