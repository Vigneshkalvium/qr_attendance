import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  // CHANGE THIS BASED ON YOUR SETUP:
  // For Android emulator: http://10.0.2.2:3000/api
  // For iOS simulator: http://localhost:3000/api
  // For physical device: http://<YOUR_LOCAL_IP>:3000/api (find IP with: ifconfig | grep "inet ")

  // Physical device uses your machine IP
  static const String baseUrl = 'http://172.16.2.93:3000/api';

  // Alternative URLs to try if primary fails
  static const List<String> fallbackUrls = [
    'http://10.0.2.2:3000/api',
    'http://localhost:3000/api',
  ];

  /// Fetch session details with fallback URLs
  static Future<Map<String, dynamic>?> getSessionDetails(int sessionId) async {
    // Try primary URL first
    var result = await _tryGetSession(baseUrl, sessionId);
    if (result != null) return result;

    // Try fallback URLs
    for (var url in fallbackUrls) {
      print('🔄 [API] Trying fallback URL: $url');
      result = await _tryGetSession(url, sessionId);
      if (result != null) return result;
    }

    print('❌ [API] All URLs failed');
    return null;
  }

  static Future<Map<String, dynamic>?> _tryGetSession(
    String base,
    int sessionId,
  ) async {
    final url = '$base/sessions/$sessionId';
    print('\n📤 [API] GET $url');
    print('🔍 [API] Fetching session ID: $sessionId');

    try {
      final response = await http
          .get(Uri.parse(url), headers: {'Content-Type': 'application/json'})
          .timeout(
            const Duration(seconds: 3),
            onTimeout: () {
              print('⏱️ [API] Request timed out after 3 seconds');
              return http.Response('', 408); // Return timeout response
            },
          );

      print('📥 [API] Response Status: ${response.statusCode}');

      if (response.statusCode == 408) {
        print('⏱️ [API] Timeout - trying next URL');
        return null;
      }

      if (response.statusCode == 200) {
        print('📥 [API] Response Body: ${response.body}');
        final data = json.decode(response.body);
        print('✅ [API] Session fetched successfully from $base');
        return data;
      } else {
        print('❌ [API] Failed to fetch session: ${response.statusCode}');
        return null;
      }
    } catch (e) {
      print('❌ [API] Network error: $e');
      return null;
    }
  }

  /// Mark attendance by scanning QR
  static Future<Map<String, dynamic>> markAttendance({
    required int studentId,
    required int sessionId,
    required String qrToken,
  }) async {
    final url = '$baseUrl/attendance/scan';
    final payload = {
      'studentId': studentId,
      'sessionId': sessionId,
      'qrToken': qrToken,
    };

    print('\n📤 [API] POST $url');
    print('📦 [API] Request Payload:');
    print('   - studentId: $studentId');
    print('   - sessionId: $sessionId');
    print('   - qrToken: $qrToken');

    try {
      final response = await http.post(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(payload),
      );

      print('📥 [API] Response Status: ${response.statusCode}');
      print('📥 [API] Response Body: ${response.body}');

      final data = json.decode(response.body);

      if (data['success'] == true) {
        print('✅ [API] Attendance marked successfully');
      } else {
        print('❌ [API] Failed: ${data['message']}');
      }

      return data;
    } catch (e) {
      print('❌ [API] Network error: $e');
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  /// Register device token for push notifications
  static Future<bool> registerDeviceToken(String deviceToken) async {
    final url = '$baseUrl/notifications/register-token';
    final payload = {
      'deviceToken': deviceToken,
      'deviceName': 'Flutter Student App',
      'studentId': 2, // TODO: Replace with actual logged-in student ID
    };

    print('\n📤 [API] POST $url');
    print('📦 [API] Registering device token for push notifications');

    try {
      final response = await http.post(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(payload),
      );

      print('📥 [API] Response Status: ${response.statusCode}');

      if (response.statusCode == 200) {
        print('✅ [API] Device token registered successfully');
        return true;
      } else {
        print('❌ [API] Failed to register token: ${response.statusCode}');
        return false;
      }
    } catch (e) {
      print('❌ [API] Network error: $e');
      return false;
    }
  }
}
