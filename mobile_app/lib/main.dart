import 'package:flutter/material.dart';
import 'services/fcm_service.dart';
import 'screens/student_home_screen.dart';

void main() async {
  // Ensure Flutter bindings are initialized
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase and FCM before running the app
  await FCMService.initializeFirebase();

  runApp(const QRAttendanceApp());
}

class QRAttendanceApp extends StatelessWidget {
  const QRAttendanceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'QR Attendance - Student',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      debugShowCheckedModeBanner: false,
      home: const StudentHomeScreen(),
    );
  }
}
