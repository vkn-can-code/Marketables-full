import 'package:flutter/material.dart';
import 'package:pinput/pinput.dart';
import 'package:go_router/go_router.dart';
import 'package:sms_autofill/sms_autofill.dart';
import 'package:mobile_flutter/services/auth_service.dart';
import 'package:mobile_flutter/main.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:mobile_flutter/providers/app_state.dart';

class VerifyOtpScreen extends StatefulWidget {
  final String phoneNumber;

  const VerifyOtpScreen({Key? key, required this.phoneNumber}) : super(key: key);

  @override
  _VerifyOtpScreenState createState() => _VerifyOtpScreenState();
}

class _VerifyOtpScreenState extends State<VerifyOtpScreen> with CodeAutoFill {
  final AuthService _auth = AuthService();
  String? _otpCode;
  bool _isLoading = false;
  final TextEditingController _pinController = TextEditingController();

  @override
  void initState() {
    super.initState();
    listenForCode();
  }

  @override
  void dispose() {
    cancel();
    _pinController.dispose();
    super.dispose();
  }

  @override
  void codeUpdated() {
    setState(() {
      _otpCode = code;
      if (_otpCode != null && _otpCode!.length == 4) {
        _pinController.text = _otpCode!;
        _verifyOtp(_otpCode!);
      }
    });
  }

  Future<void> _verifyOtp(String otp) async {
    setState(() {
      _isLoading = true;
    });

    bool success = await _auth.verifyOtp(widget.phoneNumber, otp);
    
    if (mounted) {
      setState(() {
        _isLoading = false;
      });

      if (success) {
        // Check if profile exists
        final appState = Provider.of<AppState>(context, listen: false);
        await appState.fetchProfile();
        
        final profile = appState.profileData;
        if (profile == null || (profile['fullName'] == null || profile['fullName'].toString().trim().isEmpty)) {
          context.go('/profile/create');
        } else {
          context.go('/dashboard');
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Invalid OTP. Please try again.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final defaultPinTheme = PinTheme(
      width: 60,
      height: 64,
      textStyle: const TextStyle(fontSize: 24, color: appText, fontWeight: FontWeight.bold),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
    );

    return Scaffold(
      backgroundColor: appBackground,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: appText),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 32.0, vertical: 24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Verify Phone',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                  color: appText,
                ),
              ).animate().slideY(begin: 0.2, duration: 600.ms, curve: Curves.easeOut).fade(),
              const SizedBox(height: 16),
              Text(
                'We have sent an OTP to\n${widget.phoneNumber}',
                style: TextStyle(
                  fontSize: 16,
                  height: 1.5,
                  fontWeight: FontWeight.w500,
                  color: appText.withOpacity(0.6),
                ),
              ).animate().slideY(begin: 0.2, delay: 100.ms, duration: 600.ms, curve: Curves.easeOut).fade(),
              const SizedBox(height: 48),
              
              Pinput(
                length: 4, 
                controller: _pinController,
                defaultPinTheme: defaultPinTheme,
                focusedPinTheme: defaultPinTheme.copyWith(
                  decoration: defaultPinTheme.decoration!.copyWith(
                    border: Border.all(color: appPrimary, width: 2),
                  ),
                ),
                onCompleted: (pin) => _verifyOtp(pin),
              ).animate().slideY(begin: 0.4, delay: 200.ms, duration: 600.ms, curve: Curves.easeOutCubic).fade(),
              
              const SizedBox(height: 48),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: appPrimary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 8,
                  shadowColor: appPrimary.withOpacity(0.5),
                ),
                onPressed: _isLoading ? null : () {
                  if (_pinController.text.length == 4) {
                    _verifyOtp(_pinController.text);
                  }
                },
                child: _isLoading
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3),
                      )
                    : const Text(
                        'Verify & Continue',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 0.5),
                      ),
              ).animate().slideY(begin: 0.4, delay: 300.ms, duration: 600.ms, curve: Curves.easeOutCubic).fade(),
            ],
          ),
        ),
      ),
    );
  }
}
