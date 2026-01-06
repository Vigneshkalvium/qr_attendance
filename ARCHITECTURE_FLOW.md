# Push Notification Architecture & Flow

## System Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                     QR ATTENDANCE SYSTEM                        │
│                  WITH PUSH NOTIFICATIONS                        │
└─────────────────────────────────────────────────────────────────┘

┌─────────────────────────┐
│   MENTOR'S INTERFACE    │
│  (Web/Desktop App)      │
│                         │
│  [Start Session Button] │
└────────────┬────────────┘
             │
             │ POST /api/sessions/{id}/start
             ▼
┌─────────────────────────────────────────────────────────────────┐
│                       BACKEND SERVER                            │
│                     (Node.js + Express)                        │
│                                                                 │
│  1. Update session status to "LIVE"                            │
│  2. Generate QR code with token                                │
│  3. Fetch all device tokens for batch                          │
│  4. Send notifications via Firebase Admin SDK                  │
└────────┬──────────────────────────────────────────────────────┘
         │
         │ Firebase Cloud Messaging (FCM)
         │
         ├─────────────┬─────────────┬─────────────┐
         │             │             │             │
    Device 1      Device 2      Device 3      Device 4
  (Student 1)   (Student 2)   (Student 3)   (Student 4)
         │             │             │             │
         └─────────────┴─────────────┴─────────────┘
                       │
         ┌─────────────▼─────────────┐
         │   Mobile Apps (Flutter)   │
         │    - Show Notification    │
         │    - Sound/Vibration      │
         │    - In-App Handler       │
         └─────────────┬─────────────┘
                       │
              [Students See Notification]
              [Students Open App]
                       │
                       ▼
         ┌──────────────────────────┐
         │  QR Scanner Screen       │
         │  [Scan QR Code]          │
         │  ✅ Mark Attendance      │
         └──────────────────────────┘
```

## Detailed Flow Diagram

```
TIMELINE VIEW:

0s   Mentor clicks "Start Session"
     │
     ├─► Request: POST /api/sessions/1/start
     │
1s   ├─► Database: Update session status = "LIVE"
     ├─► QRCode: Generate QR with token
     │
2s   ├─► Database: Query device_tokens WHERE batch_id = 101
     │   Result: 15 device tokens found
     │
3s   ├─► Firebase: Send multicast message to 15 devices
     │   - Title: "🎯 Session Live!"
     │   - Body: "Session 1 is now live. Mark your attendance!"
     │   - Data: { sessionId: "1", timestamp: "..." }
     │
4s   ├─► Response: {
     │     success: true,
     │     notification: {
     │       sentCount: 15,
     │       failedCount: 0
     │     }
     │   }
     │
5-30s ├─► Firebase Network: Deliver to devices
     │   (Usually arrives within 1-3 seconds)
     │
30-60s ├─► Students receive notification
     │   ├─► Android: Sound + Vibration + Notification
     │   ├─► iOS: Sound + Alert + Badge
     │   └─► All: App processes notification
     │
60s+ ├─► Student opens app/notification
     └─► Can now scan QR code
```

## Data Flow Diagram

```
┌──────────────────────────────────────────────────────────────┐
│ Mentor Interface                                             │
│ ┌─────────────────────────────────────────────────────────┐ │
│ │ Session Management                                      │ │
│ │ - View scheduled sessions                               │ │
│ │ - Click "Start Session" button for session ID: 1        │ │
│ └─────────────────────────────────────────────────────────┘ │
└──────────┬───────────────────────────────────────────────────┘
           │
           │ HTTP Request
           │ POST /api/sessions/1/start
           │
           ▼
┌──────────────────────────────────────────────────────────────┐
│ Backend - Session Controller                                 │
│ ┌─────────────────────────────────────────────────────────┐ │
│ │ startSessionAndGenerateQR(sessionId: 1)                │ │
│ │                                                         │ │
│ │ 1. Fetch session details from DB                        │ │
│ │    SQL: SELECT * FROM sessions WHERE id = 1            │ │
│ │    Result: {                                            │ │
│ │      id: 1,                                             │ │
│ │      batch_id: 101,                                     │ │
│ │      trainer_id: 1,                                     │ │
│ │      status: "SCHEDULED"                                │ │
│ │    }                                                    │ │
│ │                                                         │ │
│ │ 2. Generate QR token & expiry                           │ │
│ │    - Random 16-byte hex token                           │ │
│ │    - Expiry: 5 seconds                                  │ │
│ │                                                         │ │
│ │ 3. Update session to LIVE                               │ │
│ │    SQL: UPDATE sessions SET status = 'LIVE', ...        │ │
│ │                                                         │ │
│ │ 4. Generate QR Code Image                               │ │
│ │    - QRCode library creates data URL                    │ │
│ │                                                         │ │
│ │ 5. Send notifications to batch                          │ │
│ │    Call: sendNotificationToStudentBatch()               │ │
│ └─────────────────────────────────────────────────────────┘ │
└──────────┬───────────────────────────────────────────────────┘
           │
           ▼
┌──────────────────────────────────────────────────────────────┐
│ Notification Service                                         │
│ ┌─────────────────────────────────────────────────────────┐ │
│ │ sendNotificationToStudentBatch(batchId: 101, ...)       │ │
│ │                                                         │ │
│ │ 1. Query device tokens for batch                        │ │
│ │    SQL: SELECT device_token FROM device_tokens         │ │
│ │         WHERE student_id IN (                           │ │
│ │           SELECT id FROM users                          │ │
│ │           WHERE batch_id = 101 AND role = 'student'     │ │
│ │         )                                               │ │
│ │    Result: [                                            │ │
│ │      { device_token: "abc123...", student_id: 2 },     │ │
│ │      { device_token: "def456...", student_id: 3 },     │ │
│ │      ...                                                │ │
│ │      (15 total)                                         │ │
│ │    ]                                                    │ │
│ │                                                         │ │
│ │ 2. Create FCM message payload                           │ │
│ │    {                                                    │ │
│ │      notification: {                                    │ │
│ │        title: "🎯 Session Live!",                       │ │
│ │        body: "Session 1 is now live..."                 │ │
│ │      },                                                 │ │
│ │      data: {                                            │ │
│ │        sessionId: "1",                                  │ │
│ │        timestamp: "2025-01-05T..."                      │ │
│ │      }                                                  │ │
│ │    }                                                    │ │
│ │                                                         │ │
│ │ 3. Send via Firebase Admin SDK                          │ │
│ │    admin.messaging().sendMulticast({                    │ │
│ │      tokens: ["abc123...", "def456...", ...],           │ │
│ │      notification: {...},                               │ │
│ │      data: {...}                                        │ │
│ │    })                                                   │ │
│ │                                                         │ │
│ │ 4. Return results                                       │ │
│ │    {                                                    │ │
│ │      success: true,                                     │ │
│ │      sentCount: 15,                                     │ │
│ │      failedCount: 0                                     │ │
│ │    }                                                    │ │
│ └─────────────────────────────────────────────────────────┘ │
└──────────┬───────────────────────────────────────────────────┘
           │
           │ Firebase Cloud Messaging Network
           │
        ┌──┴──────────────────────────────────┐
        │                                      │
        ▼                                      ▼
┌─────────────────────────┐          ┌─────────────────────────┐
│ Google FCM Servers      │          │ Google FCM Servers      │
│ (Route to Android)      │          │ (Route to iOS/APNs)     │
└──────────┬──────────────┘          └──────────┬──────────────┘
           │                                    │
    ┌──────┴────┬─────┐                  ┌─────┴──────┬─────┐
    │            │     │                  │             │     │
    ▼            ▼     ▼                  ▼             ▼     ▼
┌──────┐    ┌──────┐ ┌──────┐        ┌──────┐    ┌──────┐ ┌──────┐
│Phone1│    │Phone2│ │Phone3│        │Phone4│    │Phone5│ │Phone6│
│  📱  │    │  📱  │ │  📱  │        │  📱  │    │  📱  │ │  📱  │
└──────┘    └──────┘ └──────┘        └──────┘    └──────┘ └──────┘
  │           │       │                 │          │        │
  │ (Android) │       │                 │(iOS)     │        │
  │           │       │                 │          │        │
  └───────────┴───────┴─────────────────┴──────────┴────────┘
              │
    [Notification Received by All Devices]
              │
    ┌─────────┴─────────┐
    │                   │
    ▼                   ▼
┌───────────────────────────────────────┐
│ Flutter FCM Service                   │
│ ┌─────────────────────────────────────┤
│ │ Notification Handler                │
│ │ - onMessage: App in foreground      │
│ │ - onMessageOpenedApp: Notification  │
│ │   tapped                            │
│ │ - _backgroundMessageHandler: App    │
│ │   in background                     │
│ └─────────────────────────────────────┤
└───────┬───────────────────────────────┘
        │
        ▼
┌───────────────────────────────────────┐
│ Flutter UI                            │
│ ┌─────────────────────────────────────┤
│ │ Show Notification to User           │
│ │ - System notification               │
│ │ - Sound: enabled                    │
│ │ - Vibration: enabled                │
│ │ - In-app banner (optional)          │
│ └─────────────────────────────────────┤
└───────┬───────────────────────────────┘
        │
        ▼
   [Student Taps Notification]
        │
        ▼
┌───────────────────────────────────────┐
│ Student Home Screen                   │
│ ┌─────────────────────────────────────┤
│ │ Session Details Page                │
│ │ - Session ID: 1                     │
│ │ - Batch: 101                        │
│ │ - Status: LIVE ✅                    │
│ │                                     │
│ │ [Scan QR Code Button]               │
│ └─────────────────────────────────────┤
└───────┬───────────────────────────────┘
        │
        ▼
┌───────────────────────────────────────┐
│ QR Scanner                            │
│ ┌─────────────────────────────────────┤
│ │ Point camera at QR code from        │
│ │ mentor's screen                     │
│ │                                     │
│ │ [QR Detected] ✅                    │
│ │ sessionId: 1                        │
│ │ qrToken: abc123def456...            │
│ └─────────────────────────────────────┤
└───────┬───────────────────────────────┘
        │
        │ POST /api/attendance/scan
        │ {
        │   studentId: 2,
        │   sessionId: 1,
        │   qrToken: "abc123..."
        │ }
        │
        ▼
┌───────────────────────────────────────┐
│ Backend - Attendance Controller       │
│ ┌─────────────────────────────────────┤
│ │ Verify QR token & expiry            │
│ │ Record attendance in DB             │
│ │ Return success response             │
│ └─────────────────────────────────────┤
└───────┬───────────────────────────────┘
        │
        ▼
┌───────────────────────────────────────┐
│ Database                              │
│ ┌─────────────────────────────────────┤
│ │ INSERT INTO attendance (            │
│ │   student_id: 2,                    │
│ │   session_id: 1,                    │
│ │   marked_at: NOW()                  │
│ │ )                                   │
│ └─────────────────────────────────────┤
└───────┬───────────────────────────────┘
        │
        ▼
   [Attendance Marked] ✅
```

## Database Schema Relationships

```
┌─────────────────────────┐
│      USERS TABLE        │
├─────────────────────────┤
│ id (PK)                 │
│ name                    │
│ role (trainer/student)  │
│ batch_id (FK)           │
└──────────┬──────────────┘
           │
    ┌──────┘
    │     ┌──────────────────────────┐
    │     │  SESSIONS TABLE          │
    │     ├──────────────────────────┤
    │     │ id (PK)                  │
    │     │ batch_id                 │
    │     │ trainer_id (FK→users)    │
    │     │ status (LIVE/SCHEDULED)  │
    │     │ current_qr_token         │
    │     │ qr_expires_at            │
    │     └──────┬───────────────────┘
    │            │
    │     ┌──────┘
    │     │
    ├────►├───────────────────────────────┐
    │     │  ATTENDANCE TABLE             │
    │     ├───────────────────────────────┤
    │     │ id (PK)                       │
    │     │ student_id (FK→users)         │
    │     │ session_id (FK→sessions)      │
    │     │ marked_at                     │
    │     └───────────────────────────────┘
    │
    └──────────────────────────────────┐
                                       │
                    ┌──────────────────┘
                    │
                    ▼
        ┌──────────────────────────────┐
        │ DEVICE_TOKENS TABLE (NEW)    │
        ├──────────────────────────────┤
        │ id (PK)                      │
        │ student_id (FK→users)        │
        │ device_token (TEXT, UNIQUE)  │
        │ device_name                  │
        │ created_at                   │
        │ updated_at                   │
        └──────────────────────────────┘
```

## Message Flow

```
MENTOR SIDE:
┌──────────────────┐
│ Web/Desktop App  │
│ Mentor Interface │
└────────┬─────────┘
         │ [Click Start Session]
         │
         ▼
    ┌─────────────────────────────────────┐
    │ API Request to Backend              │
    │ POST /api/sessions/1/start          │
    │ Content-Type: application/json      │
    │ Body: {}                            │
    └─────────┬───────────────────────────┘
              │
              │ (200ms)
              │
              ▼
         ┌──────────────────────────┐
         │ API Response             │
         │ {                        │
         │   "success": true,       │
         │   "sessionId": "1",      │
         │   "qrImageUrl": "...",   │
         │   "expiresAt": "...",    │
         │   "notification": {      │
         │     "sentCount": 15,     │
         │     "failedCount": 0     │
         │   }                      │
         │ }                        │
         └──────────────────────────┘
              │
         [Mentor can now show QR code]
         [to students]


STUDENT SIDE:
┌──────────────────────────┐
│ Student Mobile App       │
│ (Flutter + FCM)          │
│                          │
│ Already has device token │
│ registered with backend  │
└──────────────────────────┘
              │
              │ (listening to FCM messages)
              │
              │ ◄─────────────────────────────┐
              │                               │
              │                      ┌────────┴──────────┐
              │                      │                   │
              │                Firebase Cloud Messaging  │
              │                      │
              │ (Notification arrives 1-3 seconds)
              │
              ▼
         ┌────────────────────────────────┐
         │ Receive Notification           │
         │                                │
         │ Title: 🎯 Session Live!        │
         │ Body: Session 1 is now live.   │
         │ Data: {                        │
         │   sessionId: "1",              │
         │   timestamp: "..."             │
         │ }                              │
         └────────────────────────────────┘
              │
         [Sound + Vibration]
              │
              ▼
    ┌──────────────────────────────┐
    │ Student sees notification    │
    │ [🎯 Session Live!]           │
    │ [Session 1 is now live...]   │
    └────────────┬─────────────────┘
                 │
           ┌─────┴────────┐
           │              │
           ▼              ▼
    [Tap Notification]  [Ignore]
           │
           ▼
    ┌───────────────────────┐
    │ Open App              │
    │ Show session screen   │
    │ [Scan QR Code]        │
    └───────────────────────┘
```

---

This architecture ensures reliable, scalable push notifications for your attendance system!
