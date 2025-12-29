import 'package:flutter/material.dart';
import 'screens/student_home_screen.dart';

void main() {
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
