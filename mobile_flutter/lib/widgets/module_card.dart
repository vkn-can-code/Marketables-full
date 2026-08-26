import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_flutter/models/course_model.dart';
import 'package:mobile_flutter/main.dart';
import 'package:url_launcher/url_launcher.dart';

class ModuleCard extends StatelessWidget {
  final CourseModule module;
  final bool isLocked;
  final int index;

  const ModuleCard({
    Key? key,
    required this.module,
    required this.isLocked,
    required this.index,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: appSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isLocked ? Colors.grey[300]! : appPrimary.withOpacity(0.3),
          width: 1.0,
        ),
        boxShadow: isLocked ? [] : [
          BoxShadow(
            color: Colors.black.withOpacity(0.2), 
            blurRadius: 10, 
            spreadRadius: 1,
            offset: const Offset(0, 4)
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Material(
          color: Colors.transparent,
            child: InkWell(
              onTap: () {
                if (isLocked) {
                  showDialog(
                    context: context,
                    builder: (BuildContext context) {
                      return AlertDialog(
                        backgroundColor: appBackground,
                        title: Text('Upgrade to Premium', style: TextStyle(color: appText, fontWeight: FontWeight.bold)),
                        content: Text('This is a premium module. Please visit our web portal to upgrade your account to unlock all modules.', style: TextStyle(color: appText.withOpacity(0.6))),
                        actions: <Widget>[
                          TextButton(
                            child: Text('Cancel', style: TextStyle(color: appText)),
                            onPressed: () {
                              Navigator.of(context).pop();
                            },
                          ),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(backgroundColor: appPrimary, foregroundColor: appBackground),
                            child: Text('Upgrade Now', style: TextStyle(fontWeight: FontWeight.bold)),
                            onPressed: () {
                              Navigator.of(context).pop();
                              // Wait, we need the user ID. We can get it from Provider.
                              // Actually we can just launch the web homepage and they can login/register.
                              // Since we don't have user provider directly imported here easily, 
                              // launching the main URL is a safe fallback.
                              launchUrl(Uri.parse('http://10.0.2.2:5173/'), mode: LaunchMode.externalApplication);
                            },
                          ),
                        ],
                      );
                    },
                  );
                } else {
                  if (module.videos.isNotEmpty) {
                    context.push('/video', extra: {'video': module.videos.first, 'module': module});
                  }
                }
              },
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Row(
                  children: [
                    // Icon Container
                    Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        color: isLocked ? appBackground : appPrimary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: isLocked ? Colors.transparent : appPrimary.withOpacity(0.2)),
                      ),
                      child: Center(
                        child: Icon(
                          isLocked ? Icons.lock : Icons.play_arrow_rounded,
                          color: isLocked ? appText.withOpacity(0.4) : appPrimary,
                          size: 32,
                        ),
                      ),
                    ),
                    SizedBox(width: 20),
                    // Text
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Module ${index + 1}',
                            style: TextStyle(
                              color: isLocked ? appText.withOpacity(0.5) : appPrimary,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.0,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            module.title,
                            style: TextStyle(
                              color: isLocked ? appText.withOpacity(0.4) : appText,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 8),
                          Text(
                            '${module.videos.length} Videos',
                            style: TextStyle(color: appText.withOpacity(0.7), fontSize: 13, fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
            ),
          ),
        ),
      ),
    );
  }
}
