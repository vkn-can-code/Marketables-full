import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:mobile_flutter/providers/app_state.dart';
import 'package:mobile_flutter/main.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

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
      backgroundColor: appBackground,
      appBar: AppBar(
        title: const Text('Profile & Settings', style: TextStyle(color: appText, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: appPrimary),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 120), // Bottom padding for nav bar
        physics: const BouncingScrollPhysics(),
        children: [
          // Profile Header
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: appSurface,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 20, offset: const Offset(0, 10)),
              ],
            ),
            child: Row(
              children: [
                Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(color: appPrimary.withOpacity(0.2), blurRadius: 15, spreadRadius: 2)
                    ]
                  ),
                  child: CircleAvatar(
                    radius: 40,
                    backgroundColor: appPrimary.withOpacity(0.1),
                    child: const Icon(Icons.person, size: 40, color: appPrimary),
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        profile?['fullName'] ?? profile?['phoneNumber'] ?? 'Student Trader',
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: appText),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        (profile?['isPremium'] ?? false) ? 'Premium Plan' : 'Free Plan',
                        style: TextStyle(
                          color: (profile?['isPremium'] ?? false) ? appPrimary : appText.withOpacity(0.6), 
                          fontWeight: FontWeight.w600,
                          fontSize: 14
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.edit_square, color: appPrimary),
                  onPressed: () {
                    context.push('/profile/edit');
                  },
                ),
              ],
            ),
          ).animate().slideY(begin: 0.1, duration: 400.ms, curve: Curves.easeOutCubic).fade(),
          
          const SizedBox(height: 32),
          
          // Settings Menu
          _buildMenuSection('Account Settings', 100),
          _buildMenuItem(context, Icons.person_outline, 'Edit Profile', '/profile/edit', 150),
          _buildMenuItem(context, Icons.security, 'Security Settings', '/profile/security', 200),
          _buildMenuItem(context, Icons.notifications_none, 'Notification Settings', '/profile/notifications', 250),
          
          const SizedBox(height: 32),
          _buildMenuSection('Billing & Subscriptions', 300),
          _buildMenuItem(context, Icons.credit_card, 'Subscription & Billing', '/profile/billing', 350),
          _buildMenuItem(context, Icons.history, 'Payment History', '/profile/payments', 400),
          
          const SizedBox(height: 48),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent.withOpacity(0.1),
              foregroundColor: Colors.redAccent,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              elevation: 0,
            ),
            onPressed: () async {
              // Logout logic
              final storage = FlutterSecureStorage();
              await storage.delete(key: 'jwt_token');
              context.go('/');
            },
            child: const Text('Log Out', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          ).animate().slideY(begin: 0.2, delay: 500.ms, duration: 400.ms, curve: Curves.easeOutCubic).fade(),
        ],
      ),
    );
  }

  Widget _buildMenuSection(String title, int delayMs) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0, left: 8.0),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(color: appText.withOpacity(0.4), fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.2),
      ),
    ).animate().fadeIn(delay: Duration(milliseconds: delayMs));
  }

  Widget _buildMenuItem(BuildContext context, IconData icon, String title, String route, int delayMs) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: appSurface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: appPrimary.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: appPrimary, size: 22),
        ),
        title: Text(title, style: const TextStyle(color: appText, fontWeight: FontWeight.w600, fontSize: 16)),
        trailing: Icon(Icons.chevron_right, color: appText.withOpacity(0.3)),
        onTap: () {
          context.push(route);
        },
      ),
    ).animate().slideX(begin: 0.1, delay: Duration(milliseconds: delayMs), duration: 400.ms, curve: Curves.easeOutCubic).fade();
  }
}
