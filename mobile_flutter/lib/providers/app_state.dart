import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:mobile_flutter/models/course_model.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'dart:async';

class AppState extends ChangeNotifier {
  bool _isPremium = false;
  Map<String, double> _videoProgress = {}; // videoId -> percentage (0.0 to 1.0)
  Map<String, bool> _completedModules = {}; // moduleId -> true/false

  Map<String, dynamic>? analyticsData;
  Map<String, dynamic>? profileData;
  List<dynamic>? bookmarks;
  List<dynamic>? paymentHistory;
  bool isLoadingAnalytics = false;
  bool isLoadingProfile = false;
  bool isLoadingBookmarks = false;
  bool isLoadingPayments = false;
  Timer? _screenTimeTimer;

  AppState() {
    _startScreenTimeTracker();
  }

  @override
  void dispose() {
    _screenTimeTimer?.cancel();
    super.dispose();
  }

  void _startScreenTimeTracker() {
    // Ping backend every 60 seconds with 60s of active screen time
    _screenTimeTimer = Timer.periodic(const Duration(seconds: 60), (timer) async {
      try {
        final storage = const FlutterSecureStorage();
        String? token = await storage.read(key: 'jwt_token');
        if (token == null) return; // not logged in

        final String baseUrl = kIsWeb ? 'http://localhost:3000/api' : 'http://10.0.2.2:3000/api';
        await http.post(
          Uri.parse('$baseUrl/user/screentime'),
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({'incrementSec': 60}),
        );
      } catch (e) {
        // Silently ignore tracking errors to not disrupt user
      }
    });
  }

  Future<void> fetchUserAnalytics() async {
    isLoadingAnalytics = true;
    notifyListeners();

    try {
      final storage = const FlutterSecureStorage();
      String? token = await storage.read(key: 'jwt_token');

      final String baseUrl = kIsWeb ? 'http://localhost:3000/api' : 'http://10.0.2.2:3000/api';
      final response = await http.get(
        Uri.parse('$baseUrl/user/analytics'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        analyticsData = jsonDecode(response.body);
      }
    } catch (e) {
      print('Failed to fetch analytics: $e');
    }

    isLoadingAnalytics = false;
    notifyListeners();
  }

  Future<void> fetchProfile() async {
    isLoadingProfile = true;
    notifyListeners();
    try {
      final storage = const FlutterSecureStorage();
      String? token = await storage.read(key: 'jwt_token');
      final String baseUrl = kIsWeb ? 'http://localhost:3000/api' : 'http://10.0.2.2:3000/api';
      final response = await http.get(Uri.parse('$baseUrl/user/profile'), headers: {'Authorization': 'Bearer $token'});
      if (response.statusCode == 200) {
        profileData = jsonDecode(response.body);
        _isPremium = profileData!['isPremium'] ?? false;
      }
    } catch (e) {
      print('Failed to fetch profile: $e');
    }
    isLoadingProfile = false;
    notifyListeners();
  }

  Future<bool> updateProfile(String fullName, String email, String phoneNumber) async {
    try {
      final storage = const FlutterSecureStorage();
      String? token = await storage.read(key: 'jwt_token');
      final String baseUrl = kIsWeb ? 'http://localhost:3000/api' : 'http://10.0.2.2:3000/api';
      final response = await http.put(
        Uri.parse('$baseUrl/user/profile'),
        headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
        body: jsonEncode({'fullName': fullName, 'email': email, 'phoneNumber': phoneNumber})
      );
      if (response.statusCode == 200) {
        final updated = jsonDecode(response.body);
        if (profileData != null) {
          profileData!['fullName'] = updated['user']['fullName'];
          profileData!['email'] = updated['user']['email'];
          profileData!['phoneNumber'] = updated['user']['phoneNumber'];
        }
        notifyListeners();
        return true;
      }
    } catch (e) {
      print('Failed to update profile: $e');
    }
    return false;
  }

  Future<void> fetchBookmarks() async {
    isLoadingBookmarks = true;
    notifyListeners();
    try {
      final storage = const FlutterSecureStorage();
      String? token = await storage.read(key: 'jwt_token');
      final String baseUrl = kIsWeb ? 'http://localhost:3000/api' : 'http://10.0.2.2:3000/api';
      final response = await http.get(Uri.parse('$baseUrl/user/bookmarks'), headers: {'Authorization': 'Bearer $token'});
      if (response.statusCode == 200) {
        bookmarks = jsonDecode(response.body);
      }
    } catch (e) {
      print('Failed to fetch bookmarks: $e');
    }
    isLoadingBookmarks = false;
    notifyListeners();
  }

  Future<void> fetchPayments() async {
    isLoadingPayments = true;
    notifyListeners();
    try {
      final storage = const FlutterSecureStorage();
      String? token = await storage.read(key: 'jwt_token');
      final String baseUrl = kIsWeb ? 'http://localhost:3000/api' : 'http://10.0.2.2:3000/api';
      final response = await http.get(Uri.parse('$baseUrl/user/payments'), headers: {'Authorization': 'Bearer $token'});
      if (response.statusCode == 200) {
        paymentHistory = jsonDecode(response.body);
      }
    } catch (e) {
      print('Failed to fetch payments: $e');
    }
    isLoadingPayments = false;
    notifyListeners();
  }

  bool get isPremium => _isPremium;

  void upgradeToPremium() {
    _isPremium = true;
    notifyListeners();
  }

  void updateVideoProgress(String videoId, double progress) {
    _videoProgress[videoId] = progress;
    notifyListeners();
  }

  double getProgress(String videoId) {
    return _videoProgress[videoId] ?? 0.0;
  }

  void completeModule(String moduleId) {
    _completedModules[moduleId] = true;
    notifyListeners();
  }

  bool isModuleCompleted(String moduleId) {
    return _completedModules[moduleId] ?? false;
  }

  Course? currentCourse;
  bool isLoading = false;
  
  Future<void> fetchTimeline(String courseId) async {
    isLoading = true;
    notifyListeners();

    try {
      final storage = const FlutterSecureStorage();
      String? token = await storage.read(key: 'jwt_token');

      // Handle web vs emulator localhost
      final String baseUrl = kIsWeb ? 'http://localhost:3000/api' : 'http://10.0.2.2:3000/api';
      final url = Uri.parse('$baseUrl/course/$courseId/timeline');
      final response = await http.get(url, headers: {
        'Authorization': 'Bearer $token',
      });

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        
        // Map the Month->Week->Day structure into flat "Modules" for our UI
        // We will treat each "Day" as a "Module" for UI simplicity right now.
        List<CourseModule> parsedModules = [];
        int moduleIndex = 0;

        for (var month in data['timeline']) {
          for (var week in month['weeks']) {
            for (var day in week['days']) {
              List<VideoItem> videos = [];
              for (var v in day['videos']) {
                videos.add(VideoItem(
                  id: v['id'],
                  title: v['title'],
                  url: v['videoUrlOrId'],
                  type: v['videoType'] == 'YOUTUBE' ? VideoType.youtube : VideoType.cloudflare,
                  isFree: v['isFree'],
                  durationSeconds: 0, // Not provided by backend yet
                ));
              }

              if (videos.isNotEmpty) {
                parsedModules.add(CourseModule(
                  id: 'm_${moduleIndex++}',
                  title: '${month['month']} - ${week['week']} - ${day['day']}',
                  description: 'Daily Videos',
                  videos: videos,
                ));
              }
            }
          }
        }

        currentCourse = Course(
          id: data['course']['id'],
          title: data['course']['title'],
          modules: parsedModules,
        );
      }
    } catch (e) {
      print('Failed to fetch timeline: $e');
    }

    isLoading = false;
    notifyListeners();
  }

  bool isModuleLocked(int moduleIndex) {
    if (moduleIndex == 0) return false;
    if (currentCourse == null) return false;
    // Previous module must be completed to unlock
    String previousModuleId = currentCourse!.modules[moduleIndex - 1].id;
    return !isModuleCompleted(previousModuleId);
  }
}
