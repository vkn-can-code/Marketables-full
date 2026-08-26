import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:mobile_flutter/providers/app_state.dart';
import 'package:mobile_flutter/main.dart';

class SubscriptionBillingScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final isPremium = Provider.of<AppState>(context).isPremium;

    return Scaffold(
      backgroundColor: appBackground,
      appBar: AppBar(title: Text('Subscription & Billing'), backgroundColor: appBackground, elevation: 0),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isPremium ? [appPrimary, appPrimary.withOpacity(0.8)] : [appSurface, appSurface],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Current Plan',
                    style: TextStyle(color: isPremium ? appBackground : appText.withOpacity(0.7), fontSize: 16),
                  ),
                  SizedBox(height: 8),
                  Text(
                    isPremium ? 'Premium Member' : 'Free Account',
                    style: TextStyle(
                      color: isPremium ? appBackground : appText,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 16),
                  Text(
                    isPremium ? 'You have full access to all courses and features.' : 'You have consumed your free videos. Upgrade for unlimited access.',
                    style: TextStyle(color: isPremium ? appBackground.withOpacity(0.8) : appText.withOpacity(0.5)),
                  ),
                ],
              ),
            ),
            Spacer(),
            if (!isPremium)
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: appPrimary,
                  foregroundColor: appBackground,
                  padding: EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () async {
                  final Uri url = Uri.parse('https://themarketablestore.com/checkout');
                  if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
                    throw Exception('Could not launch web portal');
                  }
                },
                child: Text('Upgrade to Premium', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
          ],
        ),
      ),
    );
  }
}
