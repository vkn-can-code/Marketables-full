import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mobile_flutter/providers/app_state.dart';
import 'package:mobile_flutter/main.dart'; // for colors
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_animate/flutter_animate.dart';

class AnalyticsScreen extends StatefulWidget {
  @override
  _AnalyticsScreenState createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appBackground,
      appBar: AppBar(
        backgroundColor: appSurface,
        elevation: 0,
        title: const Text('Dashboard', style: TextStyle(color: appText, fontWeight: FontWeight.bold, fontSize: 24)),
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_today_outlined, color: appText, size: 24),
            onPressed: () {},
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: Consumer<AppState>(
        builder: (context, appState, child) {
          if (appState.isLoadingAnalytics) {
            return const Center(child: CircularProgressIndicator(color: appPrimary));
          }

          final data = appState.analyticsData ?? {};
          final videoProgress = data['videoProgress'] ?? {};
          final totalVideos = videoProgress['total'] ?? 0;
          final completedVideos = videoProgress['watched'] ?? 0;
          final remainingVideos = videoProgress['remaining'] ?? 0;
          final overallProgress = videoProgress['completionPercentage'] ?? 0;
          final streak = videoProgress['streak'] ?? 0;
          final totalScreenTimeSec = data['totalScreenTimeSec'] ?? 0;
          final hoursLearned = (totalScreenTimeSec / 3600.0).toStringAsFixed(1);
          
          final activePrograms = appState.programs.where((p) => p.progressPercentage > 0).toList();
          final String lastProgramTitle = activePrograms.isNotEmpty ? activePrograms.first.title : 'No active courses';


          return ListView(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 120), // Padding for nav bar
            physics: const BouncingScrollPhysics(),
            children: [
              _buildLearningProgressCard(overallProgress, totalVideos, completedVideos, remainingVideos),
              const SizedBox(height: 32),
              

              
              const Text('Activity Overview', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: appText)),
              const SizedBox(height: 16),
              _buildActivityOverview(streak, lastProgramTitle),
              
              const SizedBox(height: 32),
              
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Certificates Earned', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: appText)),
                  Text('View All', style: TextStyle(fontSize: 12, color: appPrimary, fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 16),
              _buildCertificates(),
              
              const SizedBox(height: 32),
              
              const Text('Learning Time This Month', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: appText)),
              const SizedBox(height: 16),
              _buildLearningTimeCard(hoursLearned),
            ],
          );
        },
      ),
    );
  }

  Widget _buildLearningProgressCard(int overallProgress, int totalVideos, int completedVideos, int remainingVideos) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: appAccent,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: appPrimary.withOpacity(0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Your Learning Progress', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: appPrimary)),
          const SizedBox(height: 24),
          Row(
            children: [
              SizedBox(
                width: 140,
                height: 140,
                child: Stack(
                  children: [
                    PieChart(
                      PieChartData(
                        sectionsSpace: 0,
                        centerSpaceRadius: 55,
                        startDegreeOffset: 270,
                        sections: [
                          PieChartSectionData(
                            color: const Color(0xFF0A1C40), // Dark Navy
                            value: overallProgress.toDouble(),
                            title: '',
                            radius: 12,
                          ),
                          PieChartSectionData(
                            color: appSurface,
                            value: (100 - overallProgress).toDouble(),
                            title: '',
                            radius: 12,
                          ),
                        ],
                      ),
                    ),
                    Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('$overallProgress%', style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: appText)),
                          Text('Overall Progress', style: TextStyle(fontSize: 10, color: appText.withOpacity(0.6))),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 32),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Total Videos', style: TextStyle(fontSize: 10, color: appText.withOpacity(0.6))),
                    Text('$totalVideos', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: appText)),
                    const SizedBox(height: 12),
                    Text('Completed', style: TextStyle(fontSize: 10, color: appText.withOpacity(0.6))),
                    Text('$completedVideos', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: appText)),
                    const SizedBox(height: 12),
                    Text('Remaining', style: TextStyle(fontSize: 10, color: appText.withOpacity(0.6))),
                    Text('$remainingVideos', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: appText)),
                  ],
                ),
              )
            ],
          ),
        ],
      ),
    );
  }


  Widget _buildActivityOverview(int streak, String lastProgramTitle) {
    return Row(
      children: [
        Expanded(
          child: _buildActivityCard('Last Active Course', lastProgramTitle, 'Recently', Colors.blue),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildActivityCard('Last Login', 'Today', '10:30 AM', Colors.teal),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildActivityCard('Current Streak', '$streak Days', 'Keep it up! 🔥', Colors.orange),
        ),
      ],
    );
  }

  Widget _buildActivityCard(String title, String mainValue, String subValue, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: appSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(fontSize: 9, color: color, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text(mainValue, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: appText)),
          const SizedBox(height: 4),
          Text(subValue, style: TextStyle(fontSize: 9, color: appText.withOpacity(0.5))),
        ],
      ),
    );
  }

  Widget _buildCertificates() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: appSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: const Center(
        child: Text('No certificates earned yet', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildCertificateCard(String courseName, String date) {
    return Container(
      width: 200,
      margin: const EdgeInsets.only(right: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: appSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.workspace_premium, color: Colors.orange[300], size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(courseName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                const SizedBox(height: 8),
                Text('Issued on', style: TextStyle(fontSize: 9, color: appText.withOpacity(0.5))),
                Text(date, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: appText)),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildLearningTimeCard(String hoursLearned) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: appAccent,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: appPrimary.withOpacity(0.1)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(hoursLearned, style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: appText)),
              Text('Hours', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: appText)),
            ],
          ),
          Row(
            children: [
              _buildBar(40),
              _buildBar(60),
              _buildBar(30),
              _buildBar(50),
              _buildBar(80),
              _buildBar(40),
              const SizedBox(width: 16),
              const Icon(Icons.chevron_right, color: appText),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildBar(double height) {
    return Container(
      width: 6,
      height: height,
      margin: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: appPrimary,
        borderRadius: BorderRadius.circular(3),
      ),
    );
  }
}
