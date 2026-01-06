import crypto from 'crypto';
import QRCode from 'qrcode';
import { pool } from '../db/connection.js';
import { sendNotificationToStudentBatch } from '../services/notification.service.js';

export async function getSessionDetails(sessionId) {
  const { rows } = await pool.query(
    'SELECT id, batch_id, trainer_id, status, current_qr_token, qr_expires_at FROM sessions WHERE id = $1',
    [sessionId]
  );
  return rows[0] || null;
}

export async function startSessionAndGenerateQR(sessionId) {
  // Fetch session
  const session = await getSessionDetails(sessionId);
  if (!session) {
    return { success: false, message: 'Session not found' };
  }

  // Generate new token and expiry (5 seconds)
  const qrToken = crypto.randomBytes(16).toString('hex');
  const expiresAt = new Date(Date.now() + 5000);

  // Check if this is the first time starting this session (notification not yet sent)
  const wasAlreadyLive = session.status === 'LIVE';

  // Update session to LIVE and save token + expiry
  await pool.query(
    'UPDATE sessions SET status = $1, current_qr_token = $2, qr_expires_at = $3 WHERE id = $4',
    ['LIVE', qrToken, expiresAt, sessionId]
  );

  const payload = {
    sessionId: String(sessionId),
    qrToken
  };

  // Generate QR image (data URL)
  const qrImageUrl = await QRCode.toDataURL(JSON.stringify(payload), {
    errorCorrectionLevel: 'M'
  });

  // 🔔 Send push notifications only on first session start (not on QR refresh)
  let notificationResult = { success: false, message: 'Notification already sent' };
  if (!wasAlreadyLive) {
    console.log(`\n📢 [Session] Session ${sessionId} started for first time, sending notifications to batch ${session.batch_id}`);
    notificationResult = await sendNotificationToStudentBatch(
      session.batch_id,
      sessionId,
      '🎯 Session Live!',
      `Session ${sessionId} is now live. You can mark your attendance!`
    );
  } else {
    console.log(`\n🔄 [Session] Session ${sessionId} QR refreshed (notification already sent)`);
  }

  return {
    success: true,
    sessionId: String(sessionId),
    qrImageUrl,
    expiresAt: expiresAt.toISOString(),
    notification: notificationResult
  };
}
