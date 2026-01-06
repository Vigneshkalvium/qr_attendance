import admin from 'firebase-admin';
import { readFileSync } from 'fs';
import { pool } from '../db/connection.js';

// Initialize Firebase Admin if not already initialized
let firebaseInitialized = false;

export async function initializeFirebase() {
  if (firebaseInitialized) {
    return;
  }

  try {
    // Check if FIREBASE_CREDENTIALS environment variable is set
    if (!process.env.FIREBASE_CREDENTIALS) {
      console.warn('⚠️ [FCM] FIREBASE_CREDENTIALS environment variable not set. Push notifications will be disabled.');
      console.warn('📝 [FCM] To enable notifications:');
      console.warn('   1. Go to Firebase Console and download your service account key');
      console.warn('   2. Set FIREBASE_CREDENTIALS env var with the JSON path');
      return;
    }

    // Parse the credentials from JSON file
    const credentialsPath = process.env.FIREBASE_CREDENTIALS;
    const credentialsJson = readFileSync(credentialsPath, 'utf8');
    const credentials = JSON.parse(credentialsJson);

    admin.initializeApp({
      credential: admin.credential.cert(credentials),
    });

    firebaseInitialized = true;
    console.log('✅ [FCM] Firebase Admin SDK initialized');
  } catch (error) {
    console.error('❌ [FCM] Failed to initialize Firebase Admin:', error.message);
    console.warn('⚠️ [FCM] Push notifications will not work without proper Firebase setup');
  }
}

/**
 * Register a device token for a student
 * @param {number} studentId - The student ID
 * @param {string} deviceToken - The FCM device token
 * @param {string} deviceName - Optional device name
 * @returns {Promise<boolean>} - Success status
 */
export async function registerDeviceToken(studentId, deviceToken, deviceName = 'Unknown Device') {
  try {
    console.log(`📝 [FCM] Registering token for student ${studentId}`);

    const result = await pool.query(
      `INSERT INTO device_tokens (student_id, device_token, device_name)
       VALUES ($1, $2, $3)
       ON CONFLICT (student_id, device_token) 
       DO UPDATE SET updated_at = NOW()
       RETURNING id`,
      [studentId, deviceToken, deviceName]
    );

    console.log(`✅ [FCM] Token registered: ${result.rows[0].id}`);
    return true;
  } catch (error) {
    console.error('❌ [FCM] Error registering device token:', error.message);
    return false;
  }
}

/**
 * Get all device tokens for students in a batch
 * @param {number} batchId - The batch ID
 * @returns {Promise<Array>} - Array of device tokens
 */
export async function getDeviceTokensByBatch(batchId) {
  try {
    const result = await pool.query(
      `SELECT dt.device_token, dt.student_id, u.name as student_name
       FROM device_tokens dt
       JOIN users u ON dt.student_id = u.id
       WHERE u.batch_id = $1 AND u.role = 'student'`,
      [batchId]
    );

    console.log(`📋 [FCM] Found ${result.rows.length} devices for batch ${batchId}`);
    return result.rows;
  } catch (error) {
    console.error('❌ [FCM] Error fetching device tokens:', error.message);
    return [];
  }
}

/**
 * Send push notification to all students in a batch
 * @param {number} batchId - The batch ID
 * @param {number} sessionId - The session ID
 * @param {string} title - Notification title
 * @param {string} body - Notification body
 * @returns {Promise<Object>} - Sending results
 */
export async function sendNotificationToStudentBatch(batchId, sessionId, title, body) {
  if (!firebaseInitialized || !admin.apps.length) {
    console.warn('⚠️ [FCM] Firebase not initialized. Skipping notification.');
    return { success: false, message: 'Firebase not initialized' };
  }

  try {
    console.log(`\n🔔 [FCM] Sending notification to batch ${batchId}`);
    console.log(`   Title: ${title}`);
    console.log(`   Body: ${body}`);

    const devices = await getDeviceTokensByBatch(batchId);

    if (devices.length === 0) {
      console.warn(`⚠️ [FCM] No devices found for batch ${batchId}`);
      return { success: true, sentCount: 0, failedCount: 0, message: 'No devices registered' };
    }

    const tokens = devices.map(d => d.device_token);

    const message = {
      notification: {
        title: title,
        body: body,
      },
      data: {
        sessionId: String(sessionId),
        timestamp: new Date().toISOString(),
      },
      android: {
        priority: 'high',
        notification: {
          sound: 'default',
          clickAction: 'FLUTTER_NOTIFICATION_CLICK',
        },
      },
      apns: {
        headers: {
          'apns-priority': '10',
        },
        payload: {
          aps: {
            sound: 'default',
            'content-available': 1,
          },
        },
      },
    };

    // Send to individual tokens (single send instead of multicast to avoid batch API issues)
    let successCount = 0;
    let failureCount = 0;
    const errors = [];

    console.log(`📤 [FCM] Sending ${tokens.length} individual messages...`);

    for (const token of tokens) {
      try {
        const response = await admin.messaging().send({
          token: token,
          notification: message.notification,
          data: message.data,
          android: message.android,
          apns: message.apns,
        });
        successCount++;
        console.log(`✅ [FCM] Sent to ${token.substring(0, 20)}... | MsgId: ${response}`);
      } catch (error) {
        failureCount++;
        errors.push({ token: token.substring(0, 20), error: error.message });
        console.warn(`❌ [FCM] Failed to send to ${token.substring(0, 20)}...: ${error.message}`);
      }
    }

    console.log(`✅ [FCM] Notifications sent successfully`);
    console.log(`   Total: ${successCount} sent, ${failureCount} failed`);

    if (errors.length > 0) {
      console.warn(`   Detailed errors:`, errors);
    }

    return {
      success: true,
      sentCount: successCount,
      failedCount: failureCount,
      message: `Sent to ${successCount}/${devices.length} devices`,
    };
  } catch (error) {
    console.error('❌ [FCM] Error sending notifications:', error.message);
    console.error('❌ [FCM] Full error:', JSON.stringify(error, null, 2));
    return { success: false, message: error.message };
  }
}

/**
 * Send notification to a specific student
 * @param {number} studentId - The student ID
 * @param {number} sessionId - The session ID
 * @param {string} title - Notification title
 * @param {string} body - Notification body
 * @returns {Promise<Object>} - Sending result
 */
export async function sendNotificationToStudent(studentId, sessionId, title, body) {
  if (!firebaseInitialized || !admin.apps.length) {
    console.warn('⚠️ [FCM] Firebase not initialized. Skipping notification.');
    return { success: false, message: 'Firebase not initialized' };
  }

  try {
    console.log(`\n🔔 [FCM] Sending notification to student ${studentId}`);

    const result = await pool.query(
      'SELECT device_token FROM device_tokens WHERE student_id = $1',
      [studentId]
    );

    if (result.rows.length === 0) {
      console.warn(`⚠️ [FCM] No devices found for student ${studentId}`);
      return { success: true, message: 'No devices registered' };
    }

    const tokens = result.rows.map(r => r.device_token);

    const message = {
      notification: {
        title: title,
        body: body,
      },
      data: {
        sessionId: String(sessionId),
        timestamp: new Date().toISOString(),
      },
    };

    const response = await admin.messaging().sendMulticast({
      tokens: tokens,
      ...message,
    });

    console.log(`✅ [FCM] Sent to ${response.successCount} devices`);

    return {
      success: true,
      sentCount: response.successCount,
      message: `Sent to ${response.successCount} device(s)`,
    };
  } catch (error) {
    console.error('❌ [FCM] Error sending notification:', error.message);
    return { success: false, message: error.message };
  }
}

/**
 * Remove invalid/expired token from database
 * @param {string} deviceToken - The device token to remove
 */
async function removeInvalidToken(deviceToken) {
  try {
    await pool.query(
      'DELETE FROM device_tokens WHERE device_token = $1',
      [deviceToken]
    );
    console.log(`🗑️ [FCM] Removed invalid token`);
  } catch (error) {
    console.error('❌ [FCM] Error removing invalid token:', error.message);
  }
}
