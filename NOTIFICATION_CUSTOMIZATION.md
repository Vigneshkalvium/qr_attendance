# Push Notification Customization Guide

## Notification Messages

You can customize the push notification messages that students receive when a session goes live.

### Current Implementation

**Notification Title:** `🎯 Session Live!`
**Notification Body:** `Session {sessionId} is now live. You can mark your attendance!`

### How to Customize

Edit `backend/controllers/session.controller.js` in the `startSessionAndGenerateQR` function:

```javascript
// Find this section:
const notificationResult = await sendNotificationToStudentBatch(
  session.batch_id,
  sessionId,
  '🎯 Session Live!',                                              // <- Customize title
  `Session ${sessionId} is now live. You can mark your attendance!` // <- Customize body
);
```

### Customization Examples

#### Example 1: Include Trainer/Class Name
```javascript
// First, fetch trainer info
const trainerResult = await pool.query(
  'SELECT name FROM users WHERE id = $1', 
  [session.trainer_id]
);
const trainerName = trainerResult.rows[0]?.name || 'Trainer';

// Then customize message
await sendNotificationToStudentBatch(
  session.batch_id,
  sessionId,
  `📚 Class Started - ${trainerName}`,
  `Session ${sessionId} is now live. Come mark your attendance!`
);
```

#### Example 2: Add Urgency
```javascript
await sendNotificationToStudentBatch(
  session.batch_id,
  sessionId,
  '⏰ Time-sensitive: Session Live!',
  `Session ${sessionId} started. Mark attendance within 5 minutes!`
);
```

#### Example 3: Include Time Information
```javascript
const now = new Date().toLocaleTimeString('en-US', { 
  hour: '2-digit', 
  minute: '2-digit' 
});

await sendNotificationToStudentBatch(
  session.batch_id,
  sessionId,
  '🎯 Session Live!',
  `Session started at ${now}. Scan QR code to mark attendance.`
);
```

#### Example 4: Multi-line Body
```javascript
await sendNotificationToStudentBatch(
  session.batch_id,
  sessionId,
  '📢 Attendance Window Open',
  `Session ID: ${sessionId}\nQuickly scan the QR code to mark your presence!`
);
```

## Notification Payload Structure

### What Students See

**Android:**
- Title displayed at top of notification
- Body text shows full message
- Sound: enabled by default
- Vibration: enabled by default

**iOS:**
- Title and body combined in notification center
- Sound: default notification sound
- Badge: increases app badge count

### Additional Data Sent

Along with the notification, the following data is sent to the app:

```json
{
  "sessionId": "1",
  "timestamp": "2025-01-05T10:30:00.000Z"
}
```

Apps can use this data to:
- Navigate to the specific session
- Pre-fill QR scanning screen
- Log notification analytics

## Advanced Customization

### Send Different Messages to Different Batches

Modify `session.controller.js`:

```javascript
export async function startSessionAndGenerateQR(sessionId) {
  const session = await getSessionDetails(sessionId);
  if (!session) {
    return { success: false, message: 'Session not found' };
  }

  // ... QR generation code ...

  // Get batch name for personalized message
  const batchResult = await pool.query(
    'SELECT id FROM sessions WHERE id = $1', 
    [sessionId]
  );
  
  let title = '🎯 Session Live!';
  let body = `Session ${sessionId} is now live. You can mark your attendance!`;
  
  // Customize based on batch
  if (session.batch_id === 101) {
    title = '📚 Batch 101 - Class Started!';
    body = 'Join your classmates! Scan QR to mark attendance.';
  } else if (session.batch_id === 102) {
    title = '🎓 Batch 102 - Attendance Time!';
    body = 'Session is live. Quick QR scan to mark your presence!';
  }

  const notificationResult = await sendNotificationToStudentBatch(
    session.batch_id,
    sessionId,
    title,
    body
  );

  // ... rest of function ...
}
```

### Add Emojis

Emojis work great for notifications! Try:

- 🎯 - Goal/Target
- 📚 - Study/Class
- 🎓 - Education
- ⏰ - Time/Urgent
- 📢 - Announcement
- ✅ - Confirmation
- 🔔 - Notification
- 📝 - Attendance/Note
- 🚨 - Alert
- 🎪 - Event

## Firebase Console Notifications

You can also send test notifications directly from Firebase Console:

1. Go to Firebase Console
2. Select your project
3. Go to Messaging
4. Click "Send your first message"
5. Choose "FCM Registration token"
6. Paste a student's device token
7. Enter title and body
8. Click "Send test message"

## Notification Timing

Notifications are sent immediately when mentor clicks "Start Session". 

To delay notifications or schedule them:

```javascript
// Add delay before sending (e.g., 5 seconds)
setTimeout(async () => {
  const notificationResult = await sendNotificationToStudentBatch(
    session.batch_id,
    sessionId,
    '🎯 Session Live!',
    `Session ${sessionId} is now live. You can mark your attendance!`
  );
}, 5000);
```

## Notification Frequency

Currently, when a session starts:
- One notification sent to all students in batch
- Notifications sent only once per session start

To avoid notification spam, students don't get multiple notifications for the same session.

## Monitoring Notifications

Check backend logs to see:
- How many notifications were sent
- How many failed
- Invalid tokens removed

```
✅ [FCM] Notifications sent successfully
   Total: 15 sent, 2 failed
```

## Troubleshooting Notifications

### Wrong message format?
- Check that title and body are strings
- Avoid special characters that break JSON

### Some students not getting notifications?
- Student may not have app open and permissions denied
- Device token may be invalid
- Student may have uninstalled app
- Check database for student's device tokens: `SELECT * FROM device_tokens WHERE student_id = X;`

### Notification takes too long to arrive?
- FCM delivery is usually instant but can take seconds
- Check network connectivity
- Verify Firebase credentials are correct

---

For more details on Firebase Cloud Messaging, visit:
https://firebase.google.com/docs/cloud-messaging
