import crypto from 'crypto';
import QRCode from 'qrcode';
import { pool } from '../db/connection.js';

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

  return {
    success: true,
    sessionId: String(sessionId),
    qrImageUrl,
    expiresAt: expiresAt.toISOString()
  };
}
