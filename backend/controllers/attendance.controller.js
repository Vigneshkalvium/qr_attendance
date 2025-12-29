import { pool } from '../db/connection.js';

export async function markAttendance(req, res) {
  const { studentId, sessionId, qrToken } = req.body;

  console.log('\n📥 [Attendance] POST /api/attendance/scan');
  console.log('📦 [Attendance] Request body:', req.body);

  try {
    // Validate input
    if (!studentId || !sessionId || !qrToken) {
      console.error('❌ [Attendance] Missing required fields');
      return res.status(400).json({
        success: false,
        message: 'Missing required fields: studentId, sessionId, qrToken'
      });
    }

    console.log('🔍 [Attendance] Starting transaction...');
    
    const client = await pool.connect();
    try {
      await client.query('BEGIN');
      console.log('✅ [Attendance] Transaction BEGIN');

      // 1. Fetch session
      console.log('🔍 [Attendance] Fetching session...');
      const sessionResult = await client.query(
        'SELECT * FROM sessions WHERE id = $1',
        [sessionId]
      );

      if (sessionResult.rows.length === 0) {
        console.error('❌ [Attendance] Session not found');
        await client.query('ROLLBACK');
        return res.status(404).json({ success: false, message: 'Session not found' });
      }

      const session = sessionResult.rows[0];
      console.log('✅ [Attendance] Session fetched:', session);

      // 2. Check status == LIVE
      if (session.status !== 'LIVE') {
        console.error(`❌ [Attendance] Session is ${session.status}, not LIVE`);
        await client.query('ROLLBACK');
        return res.status(400).json({
          success: false,
          message: `Session is ${session.status}, not LIVE`
        });
      }
      console.log('✅ [Attendance] Session status is LIVE');

      // 3. Check qrToken match
      if (session.current_qr_token !== qrToken) {
        console.error('❌ [Attendance] QR token mismatch');
        console.error('   Expected:', session.current_qr_token);
        console.error('   Received:', qrToken);
        await client.query('ROLLBACK');
        return res.status(400).json({ success: false, message: 'Invalid QR token' });
      }
      console.log('✅ [Attendance] QR token matched');

      // 4. Check token not expired
      const now = new Date();
      if (!session.qr_expires_at || now > new Date(session.qr_expires_at)) {
        console.error('❌ [Attendance] QR token expired');
        console.error('   Current time:', now.toISOString());
        console.error('   Expires at:', session.qr_expires_at);
        await client.query('ROLLBACK');
        return res.status(400).json({ success: false, message: 'QR token expired' });
      }
      console.log('✅ [Attendance] QR token is valid (not expired)');

      // 5. Fetch student
      console.log('🔍 [Attendance] Fetching student...');
      const studentResult = await client.query(
        'SELECT * FROM users WHERE id = $1 AND role = $2',
        [studentId, 'student']
      );

      if (studentResult.rows.length === 0) {
        console.error('❌ [Attendance] Student not found');
        await client.query('ROLLBACK');
        return res.status(404).json({ success: false, message: 'Student not found' });
      }

      const student = studentResult.rows[0];
      console.log('✅ [Attendance] Student fetched:', student);

      // 6. Check batch match
      if (student.batch_id !== session.batch_id) {
        console.error('❌ [Attendance] Batch mismatch');
        console.error('   Student batch:', student.batch_id);
        console.error('   Session batch:', session.batch_id);
        await client.query('ROLLBACK');
        return res.status(403).json({
          success: false,
          message: 'Student does not belong to this session batch'
        });
      }
      console.log('✅ [Attendance] Batch matched');

      // 7. Check if already marked
      console.log('🔍 [Attendance] Checking if attendance already marked...');
      const existingAttendance = await client.query(
        'SELECT * FROM attendance WHERE student_id = $1 AND session_id = $2',
        [studentId, sessionId]
      );

      if (existingAttendance.rows.length > 0) {
        console.warn('⚠️ [Attendance] Attendance already marked');
        await client.query('ROLLBACK');
        return res.status(409).json({
          success: false,
          message: 'Attendance already marked for this session'
        });
      }
      console.log('✅ [Attendance] No existing attendance found');

      // 8. Insert attendance
      console.log('💾 [Attendance] Inserting attendance record...');
      const insertResult = await client.query(
        'INSERT INTO attendance (student_id, session_id) VALUES ($1, $2) RETURNING *',
        [studentId, sessionId]
      );

      const attendance = insertResult.rows[0];
      console.log('✅ [Attendance] Attendance inserted:', attendance);

      await client.query('COMMIT');
      console.log('✅ [Attendance] Transaction COMMIT');

      console.log('🎉 [Attendance] Attendance marked successfully!\n');
      res.json({
        success: true,
        message: 'Attendance marked successfully',
        attendanceId: attendance.id
      });

    } catch (err) {
      await client.query('ROLLBACK');
      console.error('❌ [Attendance] Transaction ROLLBACK');
      throw err;
    } finally {
      client.release();
    }

  } catch (error) {
    console.error('❌ [Attendance] Error:', error);
    res.status(500).json({ success: false, message: 'Server error' });
  }
}
