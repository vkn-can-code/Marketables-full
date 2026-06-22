import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_flutter/models/course_model.dart';
import 'package:mobile_flutter/main.dart';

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
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isLocked 
            ? [const Color(0xFF131B36), const Color(0xFF0D142B)]
            : [const Color(0xFF1A2447), const Color(0xFF131B36)],
        ),
        border: Border.all(
          color: isLocked ? Colors.white.withOpacity(0.05) : appYellow.withOpacity(0.3),
          width: 1.0,
        ),
        boxShadow: isLocked ? [] : [
          const BoxShadow(color: Colors.black38, blurRadius: 15, spreadRadius: -5),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Material(
          color: Colors.transparent,
            child: InkWell(
              onTap: isLocked ? null : () {
                if (module.videos.isNotEmpty) {
                  context.push('/video', extra: {'video': module.videos.first, 'module': module});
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
                        color: isLocked ? Colors.white.withOpacity(0.05) : appYellow.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: isLocked ? Colors.transparent : appYellow.withOpacity(0.5)),
                      ),
                      child: Center(
                        child: Icon(
                          isLocked ? Icons.lock : Icons.play_arrow_rounded,
                          color: isLocked ? Colors.white38 : appYellow,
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
                              color: isLocked ? Colors.white38 : appYellow,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.2,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            module.title,
                            style: TextStyle(
                              color: isLocked ? Colors.white54 : Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          SizedBox(height: 8),
                          Text(
                            '${module.videos.length} Videos',
                            style: TextStyle(color: Colors.white54, fontSize: 13),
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
