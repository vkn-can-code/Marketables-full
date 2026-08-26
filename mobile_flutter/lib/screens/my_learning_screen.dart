import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mobile_flutter/providers/app_state.dart';
import 'package:mobile_flutter/main.dart'; // for colors
import 'package:go_router/go_router.dart';

class MyLearningScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appBackground,
      appBar: AppBar(
        backgroundColor: appSurface,
        elevation: 0,
        title: const Text('My Learning', style: TextStyle(color: appText, fontWeight: FontWeight.bold, fontSize: 24)),
      ),
      body: Consumer<AppState>(
        builder: (context, appState, child) {
          if (appState.isLoadingPrograms) {
            return const Center(child: CircularProgressIndicator(color: appPrimary));
          }

          final unlockedPrograms = appState.programs.where((p) => !p.isLocked).toList();

          if (unlockedPrograms.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.school_outlined, size: 64, color: appText.withOpacity(0.2)),
                  const SizedBox(height: 16),
                  const Text('No Enrolled Courses Yet', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: appText)),
                  const SizedBox(height: 8),
                  Text('Start exploring to unlock courses!', style: TextStyle(color: appText.withOpacity(0.5))),
                ],
              ),
            );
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
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: program.progressPercentage / 100.0,
                                minHeight: 6,
                                backgroundColor: Colors.grey[300],
                                valueColor: const AlwaysStoppedAnimation<Color>(appPrimary),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text('${program.progressPercentage}% Completed', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: appPrimary)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: appPrimary,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        onPressed: () async {
                          final appState = Provider.of<AppState>(context, listen: false);
                          showDialog(context: context, barrierDismissible: false, builder: (_) => const Center(child: CircularProgressIndicator()));
                          
                          await appState.fetchProgramTimeline(program.id);
                          
                          if (context.mounted) {
                            Navigator.pop(context); // Hide loading dialog
                            
                            final updatedProgram = appState.programs.firstWhere((p) => p.id == program.id);
                            
                            if (updatedProgram.modules != null && updatedProgram.modules!.isNotEmpty) {
                              // Find first module with videos
                              final moduleWithVideos = updatedProgram.modules!.firstWhere(
                                (m) => m.videos.isNotEmpty,
                                orElse: () => updatedProgram.modules!.first,
                              );
                              
                              if (moduleWithVideos.videos.isNotEmpty) {
                                context.push('/video', extra: {'video': moduleWithVideos.videos.first, 'module': moduleWithVideos});
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No videos available in this program yet.')));
                              }
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No modules available in this program yet.')));
                            }
                          }
                        },
                        child: const Text('Continue', style: TextStyle(color: appSurface)),
                      )
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
