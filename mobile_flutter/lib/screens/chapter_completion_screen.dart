import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lottie/lottie.dart';
import 'package:mobile_flutter/main.dart'; // for colors

class ChapterCompletionScreen extends StatelessWidget {
  final String chapterTitle;

  const ChapterCompletionScreen({Key? key, required this.chapterTitle}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appBackground,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Spacer(),
              // Motivational Lottie Animation
              Lottie.network(
                'https://assets2.lottiefiles.com/packages/lf20_touohxv0.json', // Celebration Animation
                height: 250,
                repeat: true,
                errorBuilder: (context, error, stackTrace) => 
                    Icon(Icons.star, size: 100, color: appPrimary), // Fallback
              ),
              SizedBox(height: 32),
              Text(
                'Great Job! 🎉',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: appPrimary,
                ),
              ),
              SizedBox(height: 16),
              Text(
                'You just completed:\n"$chapterTitle"',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  color: appText,
                ),
              ),
              SizedBox(height: 8),
              Text(
                'Keep up the momentum. Consistency is the key to mastering the markets! 🚀',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  color: appText.withOpacity(0.7),
                ),
              ),
              Spacer(),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: appPrimary,
                  foregroundColor: appBackground,
                  padding: EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () {
                  context.go('/dashboard');
                },
                icon: Icon(Icons.arrow_forward),
                label: Text(
                  'Continue to Next Chapter',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
