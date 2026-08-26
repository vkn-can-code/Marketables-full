import 'dart:io';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:mobile_number/mobile_number.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart' show kIsWeb, kReleaseMode;

class AuthService {
  final storage = const FlutterSecureStorage();
  final String baseUrl = 'https://themarketablestore.com/api/auth';

  Future<String?> getHardwareId() async {
    if (kIsWeb) {
      String? webId = await storage.read(key: 'web_device_id');
      if (webId == null) {
        webId = 'web-device-\${DateTime.now().millisecondsSinceEpoch}';
        await storage.write(key: 'web_device_id', value: webId);
      }
      return webId;
    }
    final DeviceInfoPlugin deviceInfo = DeviceInfoPlugin();
    if (Platform.isAndroid) {
      final AndroidDeviceInfo androidInfo = await deviceInfo.androidInfo;
      return androidInfo.id; // Unique ID on Android
    } else if (Platform.isIOS) {
      final IosDeviceInfo iosInfo = await deviceInfo.iosInfo;
      return iosInfo.identifierForVendor; // Unique ID on iOS
    }
    return null;
  }

  Future<String?> getPhoneNumberFromSim() async {
    if (kIsWeb) return "+1234567890"; // Mock for Web
    if (Platform.isAndroid) {
      var status = await Permission.phone.request();
      if (status.isGranted) {
        try {
          final String? mobileNumber = await MobileNumber.mobileNumber;
          if (mobileNumber != null && mobileNumber.isNotEmpty) {
            return mobileNumber;
          }
        } catch (e) {
          print("Failed to read mobile number: $e");
        }
      }
    }
    // On iOS, reading the phone number is not permitted by Apple without entitlements.
    return null;
  }

  Future<bool> login(String phoneNumber) async {
    // 1. Get Hardware ID
    String? deviceId = await getHardwareId();
    if (deviceId == null) return false;

    // 2. Clear old token before logging in to prevent stale token bugs
    await storage.delete(key: 'jwt_token');

    try {
      final response = await http.post(
        Uri.parse('$baseUrl/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'phoneNumber': phoneNumber,
          'deviceId': deviceId,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        await storage.write(key: 'jwt_token', value: data['token']);
        await storage.write(key: 'user_id', value: data['user']['id']);
        return true;
      }
    } catch (e) {
      print("Login API error: $e");
    }
    return false;
  }

  Future<bool> msg91Login(String token) async {
    // 1. Get Hardware ID
    String? deviceId = await getHardwareId();
    if (deviceId == null) return false;

    // 2. Clear old token before logging in to prevent stale token bugs
    await storage.delete(key: 'jwt_token');

    try {
      final response = await http.post(
        Uri.parse('$baseUrl/msg91-login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'access-token': token,
          'deviceId': deviceId,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        await storage.write(key: 'jwt_token', value: data['token']);
        await storage.write(key: 'user_id', value: data['user']['id']);
        return true;
      } else {
        print("MSG91 Login API failed: ${response.statusCode} - ${response.body}");
      }
    } catch (e) {
      print("MSG91 Login API error: $e");
    }
    return false;
  }

  Future<bool> sendOtp(String phoneNumber) async {
    try {
      print("Sending OTP to: $phoneNumber");
      print("URL: $baseUrl/send-otp");
      final response = await http.post(
        Uri.parse('$baseUrl/send-otp'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'phoneNumber': phoneNumber,
        }),
      );

      print("Send OTP response: ${response.statusCode} - ${response.body}");
      if (response.statusCode == 200) {
        return true;
      }
    } catch (e) {
      print("Send OTP API error: $e");
    }
    return false;
  }

  Future<bool> verifyOtp(String phoneNumber, String otp) async {
    String? deviceId = await getHardwareId();
    if (deviceId == null) return false;

    await storage.delete(key: 'jwt_token');

    try {
      final response = await http.post(
        Uri.parse('$baseUrl/verify-otp'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'phoneNumber': phoneNumber,
          'otp': otp,
          'deviceId': deviceId,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        await storage.write(key: 'jwt_token', value: data['token']);
        await storage.write(key: 'user_id', value: data['user']['id']);
        return true;
      }
    } catch (e) {
      print("Verify OTP API error: $e");
    }
    return false;
  }
}