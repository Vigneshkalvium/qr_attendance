import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../services/api_service.dart';

class QRScannerScreen extends StatefulWidget {
  final int studentId;
  final VoidCallback onAttendanceMarked;

  const QRScannerScreen({
    super.key,
    required this.studentId,
    required this.onAttendanceMarked,
  });

  @override
  State<QRScannerScreen> createState() => _QRScannerScreenState();
}

class _QRScannerScreenState extends State<QRScannerScreen> {
  MobileScannerController cameraController = MobileScannerController();
  bool isProcessing = false;

  @override
  void initState() {
    super.initState();
    print('\n📸 [Scanner] QR Scanner initialized');
    print('👤 [Scanner] Student ID: ${widget.studentId}');
  }

  @override
  void dispose() {
    print('\n📸 [Scanner] Disposing camera controller');
    cameraController.dispose();
    super.dispose();
  }

  Future<void> onQRScanned(BarcodeCapture capture) async {
    if (isProcessing) {
      print('⏳ [Scanner] Already processing, ignoring scan');
      return;
    }

    final List<Barcode> barcodes = capture.barcodes;
    if (barcodes.isEmpty) {
      print('⚠️ [Scanner] No barcodes detected');
      return;
    }

    final String? code = barcodes.first.rawValue;
    if (code == null) {
      print('⚠️ [Scanner] Barcode value is null');
      return;
    }

    setState(() => isProcessing = true);

    print('\n📸 [Scanner] QR Code scanned!');
    print('📦 [Scanner] Raw QR value: $code');

    try {
      // Parse QR payload
      print('🔍 [Scanner] Parsing JSON payload...');
      final Map<String, dynamic> payload = json.decode(code);
      print('✅ [Scanner] Payload parsed successfully:');
      print('   ${json.encode(payload)}');

      // Extract fields - handle both int and string types
      final dynamic sessionIdRaw = payload['sessionId'];
      final int sessionId = sessionIdRaw is int
          ? sessionIdRaw
          : (sessionIdRaw is String ? int.tryParse(sessionIdRaw) ?? 0 : 0);
      final String qrToken = payload['qrToken']?.toString() ?? '';

      print('\n🔍 [Scanner] Extracted fields:');
      print('   - Student ID: ${widget.studentId}');
      print('   - Session ID: $sessionId (from ${sessionIdRaw.runtimeType})');
      print('   - QR Token: $qrToken');

      // Validate payload
      if (sessionId == 0 || qrToken.isEmpty) {
        print('❌ [Scanner] Invalid payload structure');
        _showError('Invalid QR code format');
        setState(() => isProcessing = false);
        return;
      }

      print('\n✅ [Scanner] Payload validated');
      print('📤 [Scanner] Calling mark attendance API...');

      // Call attendance API
      final response = await ApiService.markAttendance(
        studentId: widget.studentId,
        sessionId: sessionId,
        qrToken: qrToken,
      );

      print('\n📥 [Scanner] API Response received:');
      print('   - Success: ${response['success']}');
      print('   - Message: ${response['message']}');
      if (response['attendanceId'] != null) {
        print('   - Attendance ID: ${response['attendanceId']}');
      }

      if (!mounted) {
        print('⚠️ [Scanner] Widget unmounted, skipping UI updates');
        return;
      }

      if (response['success'] == true) {
        print('✅ [Scanner] Attendance marked successfully!');
        _showSuccess(response['message'] ?? 'Attendance marked!');
        widget.onAttendanceMarked();
        await Future.delayed(const Duration(milliseconds: 1500));
        if (mounted) {
          print('🔙 [Scanner] Navigating back to home screen');
          Navigator.pop(context);
        }
      } else {
        print('❌ [Scanner] Failed to mark attendance');
        _showError(response['message'] ?? 'Failed to mark attendance');
      }
    } catch (e) {
      print('❌ [Scanner] Error processing QR: $e');
      _showError('Invalid QR code: $e');
    } finally {
      if (mounted) {
        setState(() => isProcessing = false);
      }
    }
  }

  void _showSuccess(String message) {
    print('✅ [Scanner] Showing success message: $message');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(
              child: Text(message, style: const TextStyle(fontSize: 16)),
            ),
          ],
        ),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showError(String message) {
    print('❌ [Scanner] Showing error message: $message');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(
              child: Text(message, style: const TextStyle(fontSize: 16)),
            ),
          ],
        ),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan QR Code'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Stack(
        children: [
          MobileScanner(controller: cameraController, onDetect: onQRScanned),

          // Processing overlay
          if (isProcessing)
            Container(
              color: Colors.black87,
              child: const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 5,
                    ),
                    SizedBox(height: 24),
                    Text(
                      'Processing...',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Marking your attendance',
                      style: TextStyle(color: Colors.white70, fontSize: 14),
                    ),
                  ],
                ),
              ),
            ),

          // Scan frame overlay
          if (!isProcessing)
            Center(
              child: Container(
                width: 250,
                height: 250,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.white, width: 3),
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),

          // Instructions at bottom
          Positioned(
            bottom: 40,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: Colors.black87,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: const Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.qr_code_scanner, color: Colors.white, size: 32),
                    SizedBox(height: 8),
                    Text(
                      'Align QR code within frame',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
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
