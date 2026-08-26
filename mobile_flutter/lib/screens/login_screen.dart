import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_flutter/services/auth_service.dart';
import 'package:mobile_flutter/main.dart'; // for colors
import 'package:mobile_flutter/screens/msg91_webview_screen.dart';
import 'package:mobile_flutter/screens/verify_otp_screen.dart';
import 'package:flutter_animate/flutter_animate.dart';

class LoginScreen extends StatefulWidget {
  @override
  _LoginScreenState createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final AuthService _auth = AuthService();
  final TextEditingController _phoneController = TextEditingController();
  bool _isLoading = false;

  void _handleLogin() async {
    String phone = _phoneController.text.trim();
    if (phone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a phone number')),
      );
      return;
    }

    if (!phone.startsWith('+91')) {
      if (phone.length == 10) {
        phone = '+91$phone';
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please enter a valid 10-digit number')),
        );
        return;
      }
    }

    setState(() {
      _isLoading = true;
    });

    if (mounted) {
      setState(() {
        _isLoading = false;
      });

      final token = await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => Msg91WebViewScreen(phoneNumber: phone),
        ),
      );

      if (token != null && token is String) {
        setState(() {
          _isLoading = true;
        });

        bool success = await _auth.msg91Login(token);

        if (mounted) {
          setState(() {
            _isLoading = false;
          });

          if (success) {
            context.go('/dashboard');
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Login failed. Please try again.')),
            );
          }
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appBackground,
      resizeToAvoidBottomInset: false, // Fixes _viewInsets.isNonNegative crash on Web
      body: Stack(
        children: [
          // Ambient Background Decorations
          Positioned(
            top: -120,
            right: -80,
            child: Container(
              width: 350,
              height: 350,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: appPrimary.withOpacity(0.06),
              ),
            ),
          ),
          Positioned(
            bottom: -60,
            left: -80,
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: appPrimary.withOpacity(0.08),
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 32.0, vertical: 24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Premium Logo
                    Center(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(28),
                        child: Image.asset(
                          'assets/app_icon.png',
                          width: 120,
                          height: 120,
                          fit: BoxFit.contain,
                        ),
                      ).animate().scale(duration: 700.ms, curve: Curves.easeOutBack).fade(),
                    ),
                    SizedBox(height: 48),
                    // Title
                    Text(
                      'Marketable',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 40,
                        fontWeight: FontWeight.w900,
                        color: appText,
                        letterSpacing: 1.2,
                        height: 1.1,
                      ),
                    ).animate().slideY(begin: 0.2, duration: 600.ms, curve: Curves.easeOut).fade(),
                    SizedBox(height: 16),
                    // Subtitle
                    Text(
                      'Master the markets with secure,\npremium education.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 17,
                        height: 1.5,
                        fontWeight: FontWeight.w500,
                        color: appText.withOpacity(0.6),
                      ),
                    ).animate().slideY(begin: 0.2, delay: 100.ms, duration: 600.ms, curve: Curves.easeOut).fade(),
                    SizedBox(height: 48),
                    // Phone Input Field
                    Container(
                      decoration: BoxDecoration(
                        color: appSurface,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 15,
                            offset: Offset(0, 5),
                          ),
                        ],
                      ),
                      child: TextField(
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        decoration: InputDecoration(
                          hintText: 'Enter Phone Number',
                          prefixIcon: Icon(Icons.phone, color: appPrimary),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: EdgeInsets.symmetric(vertical: 20, horizontal: 16),
                        ),
                      ),
                    ).animate().slideY(begin: 0.4, delay: 200.ms, duration: 600.ms, curve: Curves.easeOutCubic).fade(),
                    SizedBox(height: 24),
                    // Login Button
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: appPrimary,
                        foregroundColor: appSurface,
                        padding: EdgeInsets.symmetric(vertical: 18),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 8,
                        shadowColor: appPrimary.withOpacity(0.5),
                      ),
                      onPressed: _isLoading ? null : _handleLogin,
                      child: _isLoading
                          ? SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                color: appSurface,
                                strokeWidth: 3,
                              ),
                            )
                          : Text(
                              'Login',
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 0.5),
                            ),
                    ).animate().slideY(begin: 0.4, delay: 300.ms, duration: 600.ms, curve: Curves.easeOutCubic).fade(),

                    SizedBox(height: 32),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
