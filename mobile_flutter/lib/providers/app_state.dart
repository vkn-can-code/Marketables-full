import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:mobile_flutter/models/course_model.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart' show kIsWeb, kReleaseMode;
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
  
  List<Program> programs = [];
  bool isLoadingPrograms = false;
  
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

        final String baseUrl = 'https://themarketablestore.com/api';
        final response = await http.post(
          Uri.parse('$baseUrl/user/screentime'),
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({'incrementSec': 60}),
        );
        if (response.statusCode == 401 || response.statusCode == 403) {
          await storage.delete(key: 'jwt_token');
        }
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

      final String baseUrl = 'https://themarketablestore.com/api';
      final response = await http.get(
        Uri.parse('$baseUrl/user/analytics'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        analyticsData = jsonDecode(response.body);
        
        // Ensure some default analytics fields exist for the UI if backend doesn't provide them yet
        if (analyticsData != null) {
          analyticsData!['totalVideos'] ??= 102;
          analyticsData!['completedVideos'] ??= 80;
          analyticsData!['remainingVideos'] ??= 22;
          analyticsData!['overallProgress'] ??= 78;
          analyticsData!['streak'] ??= 7;
          analyticsData!['certificates'] ??= 3;
        }
      }
    } catch (e) {
      print('Failed to fetch analytics: $e');
    }

    isLoadingAnalytics = false;
    notifyListeners();
  }

  Future<void> fetchPrograms() async {
    isLoadingPrograms = true;
    notifyListeners();
    try {
      final storage = const FlutterSecureStorage();
      String? token = await storage.read(key: 'jwt_token');
      final String baseUrl = 'https://themarketablestore.com/api';
      final response = await http.get(Uri.parse('$baseUrl/program'), headers: {'Authorization': 'Bearer $token'});
      
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        programs = data.map((p) => Program(
          id: p['id'],
          title: p['title'],
          monthName: p['monthName'],
          year: p['year'],
          isLocked: p['isLocked'] ?? true,
          progressPercentage: p['progressPercentage'] ?? 0,
          totalVideos: p['totalVideos'] ?? 0,
          completedVideos: p['completedVideos'] ?? 0,
          thumbnailUrl: p['thumbnailUrl'] ?? '',
        )).toList();
      }
    } catch (e) {
      print('Failed to fetch programs: $e');
    }
    isLoadingPrograms = false;
    notifyListeners();
  }

  Future<void> fetchProgramTimeline(String programId) async {
    try {
      final storage = const FlutterSecureStorage();
      String? token = await storage.read(key: 'jwt_token');
      final String baseUrl = 'https://themarketablestore.com/api';
      final response = await http.get(Uri.parse('$baseUrl/program/$programId/timeline'), headers: {'Authorization': 'Bearer $token'});
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        
        List<CourseModule> parsedModules = [];
        
        if (data['modules'] != null) {
          for (var mod in data['modules']) {
            List<VideoItem> videos = [];
            for (var v in mod['videos']) {
              videos.add(VideoItem(
                id: v['id'],
                title: v['title'],
                url: v['videoUrlOrId'],
                type: VideoType.cloudflare,
                isFree: v['isFree'],
                isAccessible: v['isAccessible'] ?? v['isFree'] ?? false,
                durationSeconds: v['durationSeconds'] ?? 0,
              ));
            }
            parsedModules.add(CourseModule(
              id: mod['id'],
              title: mod['title'],
              description: mod['description'] ?? '',
              videos: videos,
            ));
          }
        }
        
        final programIndex = programs.indexWhere((p) => p.id == programId);
        if (programIndex != -1) {
          programs[programIndex].modules = parsedModules;
          notifyListeners();
        }
      }
    } catch (e) {
      print('Failed to fetch program timeline: $e');
    }
  }

  Future<void> fetchProfile() async {
    isLoadingProfile = true;
    notifyListeners();
    try {
      final storage = const FlutterSecureStorage();
      String? token = await storage.read(key: 'jwt_token');
      final String baseUrl = 'https://themarketablestore.com/api';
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
      final String baseUrl = 'https://themarketablestore.com/api';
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
      final String baseUrl = 'https://themarketablestore.com/api';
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
      final String baseUrl = 'https://themarketablestore.com/api';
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

  // Helper for dashboard_screen
  dynamic get user => profileData != null ? {'id': profileData!['id'] ?? 'guest', 'fullName': profileData!['fullName'] ?? ''} : null;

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
  
  Future<void> fetchTimeline([String? courseId]) async {
    courseId ??= '1';
    isLoading = true;
    notifyListeners();

    try {
      final storage = const FlutterSecureStorage();
      String? token = await storage.read(key: 'jwt_token');

      // Handle web vs emulator localhost
      final String baseUrl = 'https://themarketablestore.com/api';
      final url = Uri.parse('$baseUrl/course/$courseId/timeline');
      final response = await http.get(url, headers: {
        'Authorization': 'Bearer $token',
      });

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        
        if (data['course'] == null) {
          currentCourse = null;
          isLoading = false;
          notifyListeners();
          return;
        }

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
                  type: VideoType.cloudflare,
                  isFree: v['isFree'],
                  isAccessible: v['isAccessible'] ?? v['isFree'] ?? false,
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
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        // Auto-logout if token is invalid or expired
        await storage.delete(key: 'jwt_token');
      }
    } catch (e) {
      print('Failed to fetch timeline: $e');
    }

    isLoading = false;
    notifyListeners();
  }

  bool isModuleLocked(int moduleIndex) {
    // Free users can only access the first 3 modules (index 0, 1, 2)
    if (!_isPremium && moduleIndex >= 3) return true;
    
    if (moduleIndex == 0) return false;
    if (currentCourse == null) return false;
    // Previous module must be completed to unlock
    String previousModuleId = currentCourse!.modules[moduleIndex - 1].id;
    return !isModuleCompleted(previousModuleId);
  }
}