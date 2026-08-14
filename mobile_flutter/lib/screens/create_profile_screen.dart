import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:mobile_flutter/providers/app_state.dart';
import 'package:mobile_flutter/main.dart'; // for colors
import 'package:flutter_animate/flutter_animate.dart';

class CreateProfileScreen extends StatefulWidget {
  @override
  _CreateProfileScreenState createState() => _CreateProfileScreenState();
}

class _CreateProfileScreenState extends State<CreateProfileScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  bool _isLoading = false;

  void _handleSave() async {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();

    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Name is required')));
      return;
    }

    setState(() {
      _isLoading = true;
    });

    final appState = Provider.of<AppState>(context, listen: false);
    final profile = appState.profileData ?? {};
    final phone = profile['phoneNumber'] ?? '';

    bool success = await appState.updateProfile(name, email, phone);

    if (mounted) {
      setState(() {
        _isLoading = false;
      });

      if (success) {
        context.go('/dashboard');
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Failed to create profile. Try again.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appBackground,
      appBar: AppBar(
        title: const Text('Setup Profile', style: TextStyle(color: appText, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false, // Force them to create profile
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 32.0, vertical: 24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 20),
              Center(
                child: Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    color: appPrimary.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.person, size: 50, color: appPrimary),
                ),
              ).animate().scale(duration: 600.ms, curve: Curves.easeOutBack).fade(),
              const SizedBox(height: 32),
              
              const Text(
                'Tell us about yourself',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: appText),
              ).animate().slideY(begin: 0.2, duration: 600.ms, curve: Curves.easeOut).fade(),
              const SizedBox(height: 12),
              Text(
                'Complete your profile to get the best learning experience.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: appText.withOpacity(0.6)),
              ).animate().slideY(begin: 0.2, delay: 100.ms, duration: 600.ms, curve: Curves.easeOut).fade(),
              
              const SizedBox(height: 48),
              
              // Name Input
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 15, offset: const Offset(0, 5))],
                ),
                child: TextField(
                  controller: _nameController,
                  decoration: InputDecoration(
                    hintText: 'Full Name',
                    prefixIcon: const Icon(Icons.person_outline, color: appPrimary),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                    contentPadding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
                  ),
                ),
              ).animate().slideY(begin: 0.4, delay: 200.ms, duration: 600.ms, curve: Curves.easeOutCubic).fade(),
              
              const SizedBox(height: 24),
              
              // Email Input
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 15, offset: const Offset(0, 5))],
                ),
                child: TextField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    hintText: 'Email Address (Optional)',
                    prefixIcon: const Icon(Icons.email_outlined, color: appPrimary),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                    contentPadding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
                  ),
                ),
              ).animate().slideY(begin: 0.4, delay: 300.ms, duration: 600.ms, curve: Curves.easeOutCubic).fade(),
              
              const SizedBox(height: 48),
              
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: appPrimary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: 8,
                  shadowColor: appPrimary.withOpacity(0.5),
                ),
                onPressed: _isLoading ? null : _handleSave,
                child: _isLoading
                    ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3))
                    : const Text('Save Profile', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
              ).animate().slideY(begin: 0.4, delay: 400.ms, duration: 600.ms, curve: Curves.easeOutCubic).fade(),
            ],
          ),
        ),
      ),
    );
  }
}
