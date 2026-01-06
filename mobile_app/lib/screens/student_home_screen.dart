import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'qr_scanner_screen.dart';

class StudentHomeScreen extends StatefulWidget {
  const StudentHomeScreen({super.key});

  @override
  State<StudentHomeScreen> createState() => _StudentHomeScreenState();
}

class _StudentHomeScreenState extends State<StudentHomeScreen> {
  // Hardcoded for demo - In production, get from login/auth
  final int studentId = 4; // Assume student with ID 2
  final int sessionId = 4; // Demo session

  Map<String, dynamic>? sessionData;
  bool isLoading = true;
  String? errorMessage;
  int retryCount = 0;
  bool attendanceMarked = false;
  String? attendanceMarkedMessage;

  @override
  void initState() {
    super.initState();
    print('\n🏠 [HomeScreen] Initializing StudentHomeScreen');
    print('👤 [HomeScreen] Student ID: $studentId');
    print('📋 [HomeScreen] Session ID: $sessionId');
    print('🌐 [HomeScreen] API Base URL: ${ApiService.baseUrl}');
    fetchSessionDetails();
  }

  Future<void> fetchSessionDetails() async {
    print(
      '\n🔄 [HomeScreen] Fetching session details... (Attempt ${retryCount + 1})',
    );
    final startTime = DateTime.now();

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final data = await ApiService.getSessionDetails(sessionId);

      final duration = DateTime.now().difference(startTime);
      print('⏱️ [HomeScreen] Request took ${duration.inMilliseconds}ms');

      setState(() {
        sessionData = data;
        isLoading = false;
        retryCount = 0;
      });

      if (data != null && data['success'] == true) {
        print('✅ [HomeScreen] Session data loaded successfully');
        print('📊 [HomeScreen] Session details:');
        final session = data['session'];
        print('   - Session ID: ${session['id']}');
        print('   - Batch ID: ${session['batch_id']}');
        print('   - Trainer ID: ${session['trainer_id']}');
        print('   - Status: ${session['status']}');
      } else {
        print('❌ [HomeScreen] Failed to load session data');
        setState(() {
          errorMessage = 'Failed to load session. Please check your network.';
        });
      }
    } catch (e) {
      print('❌ [HomeScreen] Exception: $e');
      setState(() {
        isLoading = false;
        errorMessage = 'Network error: ${e.toString()}';
      });
    }
  }

  Future<void> retryFetch() async {
    retryCount++;
    if (retryCount > 3) {
      setState(() {
        errorMessage =
            'Unable to connect after multiple attempts. Check:\n'
            '• Backend is running on port 3000\n'
            '• Correct baseUrl in api_service.dart\n'
            '• Network permissions enabled';
      });
      return;
    }
    await fetchSessionDetails();
  }

  void openQRScanner() {
    print('\n📸 [HomeScreen] Opening QR scanner...');
    print('👤 [HomeScreen] Passing student ID: $studentId');

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => QRScannerScreen(
          studentId: studentId,
          onAttendanceMarked: () {
            print('\n✅ [HomeScreen] Attendance marked callback received');
            setState(() {
              attendanceMarked = true;
              attendanceMarkedMessage = 'Attendance Marked Successfully!';
            });
            print('🔄 [HomeScreen] Refreshing session data...');
            fetchSessionDetails();

            // Reset the success message after 3 seconds
            Future.delayed(const Duration(seconds: 3), () {
              if (mounted) {
                setState(() {
                  attendanceMarked = false;
                });
              }
            });
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('QR Attendance - Student'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: isLoading
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 16),
                  Text(
                    'Loading session...',
                    style: const TextStyle(fontSize: 16),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Attempt ${retryCount + 1}',
                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  ),
                  if (retryCount > 0) ...[
                    const SizedBox(height: 16),
                    TextButton(
                      onPressed: () {
                        retryCount = 0;
                        fetchSessionDetails();
                      },
                      child: const Text('Cancel'),
                    ),
                  ],
                ],
              ),
            )
          : sessionData == null || sessionData!['success'] != true
          ? _buildErrorState()
          : _buildSessionDetails(),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64, color: Colors.red),
            const SizedBox(height: 16),
            const Text(
              'Failed to load session',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            if (errorMessage != null)
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.red[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red[200]!),
                ),
                child: Text(
                  errorMessage!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.black87, fontSize: 13),
                ),
              )
            else
              const Text(
                'Please check your network connection',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: retryFetch,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSessionDetails() {
    final session = sessionData!['session'];
    final status = session['status'] ?? 'UNKNOWN';
    final isLive = status == 'LIVE';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Session Info Card
          Card(
            elevation: 4,
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.school, color: Theme.of(context).primaryColor),
                      const SizedBox(width: 8),
                      Text(
                        'Session Details',
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const Divider(height: 24),
                  _buildDetailRow(
                    Icons.person,
                    'Student ID',
                    studentId.toString(),
                  ),
                  _buildDetailRow(
                    Icons.assignment,
                    'Session ID',
                    session['id'].toString(),
                  ),
                  _buildDetailRow(
                    Icons.group,
                    'Batch ID',
                    session['batch_id'].toString(),
                  ),
                  _buildDetailRow(
                    Icons.person_outline,
                    'Trainer ID',
                    session['trainer_id'].toString(),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(Icons.info_outline, size: 20),
                      const SizedBox(width: 8),
                      const Text(
                        'Status: ',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: isLive ? Colors.green : Colors.orange,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          status,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Mark Attendance Button
          ElevatedButton.icon(
            onPressed: isLive && !attendanceMarked ? openQRScanner : null,
            icon: Icon(
              attendanceMarked ? Icons.check_circle : Icons.qr_code_scanner,
              size: 32,
            ),
            label: Text(
              attendanceMarked
                  ? 'Attendance Marked Successfully'
                  : 'Mark Attendance',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 18),
              backgroundColor: attendanceMarked
                  ? Colors.green
                  : isLive
                  ? Colors.blue
                  : Colors.grey,
              foregroundColor: Colors.white,
              disabledBackgroundColor: Colors.grey[300],
              disabledForegroundColor: Colors.grey[600],
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),

          const SizedBox(height: 12),

          if (!isLive)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange[50],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orange[200]!),
              ),
              child: Row(
                children: [
                  Icon(Icons.warning_amber, color: Colors.orange[700]),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Session must be LIVE to mark attendance',
                      style: TextStyle(color: Colors.black87, fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),

          const SizedBox(height: 16),

          // Refresh Button
          OutlinedButton.icon(
            onPressed: fetchSessionDetails,
            icon: const Icon(Icons.refresh),
            label: const Text('Refresh Session'),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.grey[600]),
          const SizedBox(width: 8),
          Text(
            '$label: ',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
          Text(value, style: const TextStyle(fontSize: 15)),
        ],
      ),
    );
  }
}
