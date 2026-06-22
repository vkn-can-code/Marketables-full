import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:mobile_flutter/providers/app_state.dart';
import 'package:mobile_flutter/widgets/module_card.dart';
import 'package:mobile_flutter/main.dart';
import 'package:flutter/rendering.dart';
import 'package:mobile_flutter/screens/bookmarks_screen.dart';
import 'package:mobile_flutter/screens/analytics_screen.dart';
import 'package:mobile_flutter/screens/profile_screen.dart';
import 'package:mobile_flutter/models/course_model.dart';
import 'package:google_nav_bar/google_nav_bar.dart';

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

    // Fetch the timeline for a default course (in a real app, this would be passed from a course selector)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<AppState>(context, listen: false).fetchTimeline('some-course-id');
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appDarkBlue,
      body: Consumer<AppState>(
        builder: (context, appState, child) {
          final course = appState.currentCourse;
          
          if (appState.isLoading || course == null) {
            return const Center(child: CircularProgressIndicator(color: appYellow));
          }

          return Stack(
            children: [
              // Ambient Glowing Orbs Background
              Positioned(
                top: -150,
                left: -150,
                child: Container(
                  width: 400,
                  height: 400,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        appYellow.withOpacity(0.15),
                        appYellow.withOpacity(0.0),
                      ],
                    ),
                  ),
                ).animate(onPlay: (controller) => controller.repeat(reverse: true)).scaleXY(end: 1.2, duration: 4.seconds),
              ),
              Positioned(
                bottom: 50,
                right: -200,
                child: Container(
                  width: 500,
                  height: 500,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        Colors.blueAccent.withOpacity(0.1),
                        Colors.blueAccent.withOpacity(0.0),
                      ],
                    ),
                  ),
                ).animate(onPlay: (controller) => controller.repeat(reverse: true)).scaleXY(end: 1.1, duration: 5.seconds),
              ),
              
              // Main Tab Content via IndexedStack
              IndexedStack(
                index: _selectedIndex,
                children: [
                  _buildDashboardContent(appState, course),
                  const BookmarksScreen(videoId: ''),
                  AnalyticsScreen(),
                  ProfileDashboardScreen(),
                ],
              ),

              // Auto-seeking Bottom Navigation Bar
              AnimatedPositioned(
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeOutCubic,
                bottom: _isNavBarVisible ? 24 : -100,
                left: 24,
                right: 24,
                child: _buildFloatingNavBar(context),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildDashboardContent(AppState appState, Course course) {
    return CustomScrollView(
      controller: _scrollController,
      physics: const BouncingScrollPhysics(),
      slivers: [
        // Glassmorphic App Bar
        SliverAppBar(
                    expandedHeight: 120.0,
                    floating: true,
                    pinned: true,
                    backgroundColor: Colors.transparent,
                    elevation: 0,
                    flexibleSpace: ClipRRect(
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [appDarkBlue.withOpacity(0.95), appDarkBlue.withOpacity(0.0)],
                            ),
                          ),
                          child: FlexibleSpaceBar(
                            titlePadding: const EdgeInsets.only(left: 24, bottom: 16),
                            title: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 32,
                                  height: 32,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF0B132B),
                                    shape: BoxShape.circle,
                                    border: Border.all(color: appYellow, width: 1.5),
                                    boxShadow: [
                                      BoxShadow(
                                        color: appYellow.withOpacity(0.4),
                                        blurRadius: 10,
                                        spreadRadius: -1,
                                      ),
                                    ],
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(4.0),
                                    child: ClipOval(
                                      child: Image.asset(
                                        'assets/app_icon.png',
                                        fit: BoxFit.contain,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                const Text(
                                  'Marketables',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    actions: [
                      Padding(
                        padding: const EdgeInsets.only(right: 16.0),
                        child: Center(
                          child: InkWell(
                            onTap: () => context.push('/profile'),
                            borderRadius: BorderRadius.circular(24),
                            child: Hero(
                              tag: 'profile_avatar',
                              child: Container(
                                padding: const EdgeInsets.all(2),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(color: appYellow, width: 2),
                                ),
                                child: const CircleAvatar(
                                  radius: 18,
                                  backgroundColor: appDarkBlue,
                                  child: Icon(Icons.person, color: appYellow, size: 20),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ).animate().fade(duration: 500.ms).slideX(begin: 0.5),
                    ],
                  ),
                  
                  // Dashboard Body
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Greeting
                          const Text(
                            'Welcome back,',
                            style: TextStyle(color: Colors.white70, fontSize: 16),
                          ).animate().fade(delay: 100.ms).slideY(begin: 0.2),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                            decoration: BoxDecoration(
                              gradient: appState.isPremium 
                                ? LinearGradient(colors: [appYellow.withOpacity(0.8), appYellow])
                                : const LinearGradient(colors: [Colors.white12, Colors.white24]),
                              borderRadius: BorderRadius.circular(30),
                              boxShadow: appState.isPremium ? [BoxShadow(color: appYellow.withOpacity(0.3), blurRadius: 10, spreadRadius: 1)] : [],
                            ),
                            child: Text(
                              appState.isPremium ? 'PREMIUM MEMBER' : 'FREE ACCOUNT',
                              style: TextStyle(
                                color: appState.isPremium ? appDarkBlue : Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.1,
                              ),
                            ),
                          ).animate().fade(delay: 200.ms).scale(begin: const Offset(0.8, 0.8)),
                          
                          const SizedBox(height: 32),
                          
                          // Continue Learning Floating Card
                          if (course.modules.isNotEmpty && course.modules.first.videos.isNotEmpty)
                            Builder(
                              builder: (context) {
                                // Find the first unlocked, uncompleted module, or just the first module
                                CourseModule? targetModule;
                                VideoItem? targetVideo;
                                
                                for (int i = 0; i < course.modules.length; i++) {
                                  if (!appState.isModuleLocked(i) && !appState.isModuleCompleted(course.modules[i].id)) {
                                    targetModule = course.modules[i];
                                    if (targetModule.videos.isNotEmpty) {
                                      targetVideo = targetModule.videos.first;
                                      break;
                                    }
                                  }
                                }
                                
                                targetModule ??= course.modules.first;
                                targetVideo ??= targetModule.videos.first;
                                
                                final double progress = appState.getProgress(targetVideo.id);
                                final int progressPercent = (progress * 100).toInt();

                                return Container(
                                  decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(24),
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  Colors.white.withOpacity(0.1),
                                  Colors.white.withOpacity(0.02),
                                ],
                              ),
                              border: Border.all(color: Colors.white.withOpacity(0.1)),
                              boxShadow: const [
                                BoxShadow(color: Colors.black26, blurRadius: 20, spreadRadius: -5),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(24),
                              child: BackdropFilter(
                                filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                                child: Padding(
                                  padding: const EdgeInsets.all(24.0),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: const [
                                          Text('Continue Learning', style: TextStyle(color: Colors.white70, fontSize: 14)),
                                          Icon(Icons.bolt, color: appYellow),
                                        ],
                                      ),
                                      const SizedBox(height: 12),
                                      Text(
                                        '${targetModule!.title}: ${targetVideo!.title}',
                                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white),
                                      ),
                                      const SizedBox(height: 24),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: ClipRRect(
                                              borderRadius: BorderRadius.circular(10),
                                              child: LinearProgressIndicator(
                                                value: progress > 0 ? progress : 0.05, // Minimum visual width
                                                minHeight: 8,
                                                backgroundColor: Colors.white12,
                                                valueColor: const AlwaysStoppedAnimation<Color>(appYellow),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 16),
                                          Text('$progressPercent%', style: const TextStyle(color: appYellow, fontWeight: FontWeight.w900, fontSize: 16)),
                                        ],
                                      ),
                                      const SizedBox(height: 24),
                                      SizedBox(
                                        width: double.infinity,
                                        child: ElevatedButton.icon(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: appYellow,
                                            foregroundColor: appDarkBlue,
                                            padding: const EdgeInsets.symmetric(vertical: 16),
                                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                            elevation: 8,
                                            shadowColor: appYellow.withOpacity(0.4),
                                          ),
                                          onPressed: () {
                                            context.push('/video', extra: {'video': targetVideo, 'module': targetModule});
                                          },
                                          icon: const Icon(Icons.play_arrow_rounded, size: 28),
                                          label: const Text('Resume Video', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ).animate().fade(delay: 300.ms).slideY(begin: 0.1);
                              },
                            ),
                          
                          const SizedBox(height: 40),
                          
                          // My Courses Header
                          const Text(
                            'My Courses',
                            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: 0.5),
                          ).animate().fade(delay: 400.ms),
                          const SizedBox(height: 8),
                          Text(
                            course.title,
                            style: const TextStyle(fontSize: 16, color: appYellow, fontWeight: FontWeight.w600),
                          ).animate().fade(delay: 500.ms),
                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                  ),
                  
                  // Module Cards List
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final module = course.modules[index];
                          final isLocked = appState.isModuleLocked(index);
                          return ModuleCard(
                            module: module,
                            isLocked: isLocked,
                            index: index,
                          ).animate().fade(delay: (600 + (index * 100)).ms).slideX(begin: 0.1);
                        },
                        childCount: course.modules.length,
                      ),
                    ),
                  ),
                  
        const SliverToBoxAdapter(child: SizedBox(height: 120)), // Space for the floating navbar
      ],
    );
  }

  Widget _buildFloatingNavBar(BuildContext context) {
    final Color activeBgColor = const Color(0xFF4C532B); // Olive background
    final Color activeContentColor = const Color(0xFFE2F835); // Bright yellow/lime
    final Color inactiveIconColor = const Color(0xFF8E9298); // Light grey

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2128), // Dark grey solid background
        borderRadius: BorderRadius.circular(40),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.4),
            blurRadius: 20,
            spreadRadius: 2,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: GNav(
        gap: 8,
        activeColor: activeContentColor,
        iconSize: 24,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        tabBackgroundColor: activeBgColor,
        color: inactiveIconColor,
        tabs: const [
          GButton(
            icon: Icons.home_filled,
            text: 'Home',
          ),
          GButton(
            icon: Icons.bookmark,
            text: 'Bookmarks',
          ),
          GButton(
            icon: Icons.analytics_rounded,
            text: 'Analytics',
          ),
          GButton(
            icon: Icons.person,
            text: 'Profile',
          ),
        ],
        selectedIndex: _selectedIndex,
        onTabChange: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
      ),
    );
  }
}
