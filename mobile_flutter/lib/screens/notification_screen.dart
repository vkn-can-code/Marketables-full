import 'package:flutter/material.dart';
import 'package:mobile_flutter/main.dart';
import 'package:flutter_animate/flutter_animate.dart';

class NotificationScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appBackground,
      appBar: AppBar(
        title: const Text('Notifications', style: TextStyle(color: appText, fontWeight: FontWeight.bold)),
        backgroundColor: appSurface,
        elevation: 0,
        iconTheme: const IconThemeData(color: appPrimary),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.notifications_off_outlined, size: 80, color: appText.withOpacity(0.2))
                .animate()
                .scale(duration: 600.ms, curve: Curves.easeOutBack),
            const SizedBox(height: 16),
            const Text(
              'No Notifications',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: appText),
            ).animate().slideY(begin: 0.2, duration: 600.ms, curve: Curves.easeOut).fade(),
            const SizedBox(height: 8),
            Text(
              'You have no new notifications right now.\nCheck back later!',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: appText.withOpacity(0.6)),
            ).animate().slideY(begin: 0.2, delay: 100.ms, duration: 600.ms, curve: Curves.easeOut).fade(),
          ],
        ),
      ),
    );
  }
}
