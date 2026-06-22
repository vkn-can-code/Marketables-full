import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mobile_flutter/providers/app_state.dart';
import 'package:mobile_flutter/main.dart'; // for colors
import 'dart:ui';

class AnalyticsScreen extends StatefulWidget {
  @override
  _AnalyticsScreenState createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<AppState>(context, listen: false).fetchUserAnalytics();
    });
  }

  String _formatScreenTime(int totalSeconds) {
    int hours = totalSeconds ~/ 3600;
    int minutes = (totalSeconds % 3600) ~/ 60;
    if (hours > 0) {
      return '${hours}h ${minutes}m';
    }
    return '${minutes}m';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appDarkBlue,
      appBar: AppBar(
        title: const Text('My Analytics', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: appDarkBlue,
        elevation: 0,
      ),
      body: Consumer<AppState>(
        builder: (context, appState, child) {
          if (appState.isLoadingAnalytics) {
            return const Center(child: CircularProgressIndicator(color: appYellow));
          }

          final data = appState.analyticsData;
          if (data == null) {
            return const Center(child: Text("No analytics data found.", style: TextStyle(color: Colors.white70)));
          }

          final int totalVideos = appState.currentCourse?.modules.fold(0, (sum, m) => sum! + (m.videos.length)) ?? 0;
          final int watchedVideos = data['totalVideosWatched'] ?? 0;
          final double watchProgress = totalVideos > 0 ? watchedVideos / totalVideos : 0.0;
          final int screenTimeSec = data['totalScreenTimeSec'] ?? 0;

          return ListView(
            padding: const EdgeInsets.all(24),
            children: [
              _buildStatCard(
                context: context,
                title: "App Screen Time",
                value: _formatScreenTime(screenTimeSec),
                icon: Icons.timer,
                color: Colors.blueAccent,
                subtitle: "Time spent learning in-app",
              ),
              const SizedBox(height: 24),
              _buildStatCard(
                context: context,
                title: "Videos Watched",
                value: "$watchedVideos / $totalVideos",
                icon: Icons.play_circle_fill,
                color: appYellow,
                subtitle: "Total videos completed out of all modules",
                child: Padding(
                  padding: const EdgeInsets.only(top: 16.0),
                  child: LinearProgressIndicator(
                    value: watchProgress,
                    backgroundColor: Colors.white12,
                    valueColor: const AlwaysStoppedAnimation<Color>(appYellow),
                    minHeight: 10,
                    borderRadius: BorderRadius.circular(10),
                  ),
                )
              ),
              const SizedBox(height: 24),
              const Text("Recent Quizzes", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              ..._buildQuizList(data['quizzes']?['attempts'] ?? []),
              const SizedBox(height: 120), // padding for navbar
            ],
          );
        },
      ),
    );
  }

  Widget _buildStatCard({
    required BuildContext context,
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    String? subtitle,
    Widget? child,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(color: Colors.white70, fontSize: 14)),
                    const SizedBox(height: 4),
                    Text(value, style: TextStyle(color: color, fontSize: 24, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ],
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 12),
            Text(subtitle, style: const TextStyle(color: Colors.white54, fontSize: 13)),
          ],
          if (child != null) child,
        ],
      ),
    );
  }

  List<Widget> _buildQuizList(List<dynamic> attempts) {
    if (attempts.isEmpty) {
      return [
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 20),
          child: Text("No quizzes taken yet.", style: TextStyle(color: Colors.white54)),
        )
      ];
    }
    
    return attempts.map((qa) {
      return Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.03),
          borderRadius: BorderRadius.circular(12),
        ),
        child: ListTile(
          leading: const Icon(Icons.assignment_turned_in, color: appYellow),
          title: Text(qa['quizTitle'] ?? 'Quiz', style: const TextStyle(color: Colors.white)),
          trailing: Text("Score: ${qa['score']}", style: const TextStyle(color: appYellow, fontWeight: FontWeight.bold, fontSize: 16)),
        ),
      );
    }).toList();
  }
}
