import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:mobile_flutter/providers/app_state.dart';
import 'package:mobile_flutter/main.dart'; // for colors

class ProfileDashboardScreen extends StatefulWidget {
  @override
  _ProfileDashboardScreenState createState() => _ProfileDashboardScreenState();
}

class _ProfileDashboardScreenState extends State<ProfileDashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<AppState>(context, listen: false).fetchProfile();
    });
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final profile = appState.profileData;
    
    return Scaffold(
      backgroundColor: appDarkBlue,
      appBar: AppBar(
        title: Text('Profile & Settings'),
        backgroundColor: appDarkBlue,
        elevation: 0,
      ),
      body: ListView(
        padding: EdgeInsets.all(24),
        children: [
          // Profile Header
          Row(
            children: [
              CircleAvatar(
                radius: 40,
                backgroundColor: appYellow.withOpacity(0.2),
                child: Icon(Icons.person, size: 40, color: appYellow),
              ),
              SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile?['fullName'] ?? profile?['email'] ?? profile?['phoneNumber'] ?? 'Student Trader',
                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                    SizedBox(height: 4),
                    Text(
                      (profile?['isPremium'] ?? false) ? 'Premium Plan' : 'Free Plan',
                      style: TextStyle(color: (profile?['isPremium'] ?? false) ? appYellow : Colors.white70),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: Icon(Icons.edit, color: Colors.white70),
                onPressed: () {
                  // Navigate to Edit Profile
                },
              ),
            ],
          ),
          SizedBox(height: 40),
          
          // Settings Menu
          _buildMenuSection('Account Settings'),
          _buildMenuItem(context, Icons.person_outline, 'Edit Profile', '/profile/edit'),
          _buildMenuItem(context, Icons.security, 'Security Settings', '/profile/security'),
          _buildMenuItem(context, Icons.notifications_none, 'Notification Settings', '/profile/notifications'),
          
          SizedBox(height: 24),
          _buildMenuSection('Billing & Subscriptions'),
          _buildMenuItem(context, Icons.credit_card, 'Subscription & Billing', '/profile/billing'),
          _buildMenuItem(context, Icons.history, 'Payment History', '/profile/payments'),
          
          SizedBox(height: 40),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent.withOpacity(0.1),
              foregroundColor: Colors.redAccent,
              padding: EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () {
              context.go('/');
            },
            child: Text('Log Out'),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuSection(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Text(
        title,
        style: TextStyle(color: appYellow, fontSize: 16, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildMenuItem(BuildContext context, IconData icon, String title, String route) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Container(
        padding: EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: Colors.white70),
      ),
      title: Text(title, style: TextStyle(color: Colors.white)),
      trailing: Icon(Icons.chevron_right, color: Colors.white38),
      onTap: () {
        context.push(route);
      },
    );
  }
}
