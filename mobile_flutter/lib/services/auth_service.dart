import 'dart:io';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:mobile_number/mobile_number.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

class AuthService {
  final storage = const FlutterSecureStorage();
  final String baseUrl = kIsWeb ? 'http://localhost:3000/api/auth' : 'http://10.0.2.2:3000/api/auth';

  Future<String?> getHardwareId() async {
    if (kIsWeb) return 'web-device-id-mock';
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

  Future<bool> login() async {
    // 1. Get Hardware ID
    String? deviceId = await getHardwareId();
    if (deviceId == null) return false;

    // 2. Clear old token before logging in to prevent stale token bugs
    await storage.delete(key: 'jwt_token');

    // 3. Fallback to SIM registration
    String? phoneNumber = await getPhoneNumberFromSim();
    
    // In a real app, if `phoneNumber` is null (e.g. iOS), we'd trigger an SMS OTP flow here.
    if (phoneNumber == null) {
      phoneNumber = "+1234567890"; // Mocking for iOS/Demo purposes
    }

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
}
