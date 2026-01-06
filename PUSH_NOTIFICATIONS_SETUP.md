# Push Notification Setup Guide

This guide explains how to set up push notifications for the QR Attendance system.

## Overview

When a mentor initiates a session, all students in that batch will receive a push notification letting them know that the session is live and they can mark their attendance.

## Architecture

1. **Frontend (Flutter)**: 
   - Uses Firebase Cloud Messaging (FCM) to receive notifications
   - Registers device token with backend on first launch
   
2. **Backend (Node.js)**:
   - Stores device tokens in `device_tokens` table
   - Uses Firebase Admin SDK to send bulk notifications
   - Automatically sends notifications when session status changes to LIVE

3. **Database**:
   - New `device_tokens` table stores FCM tokens linked to students

## Setup Steps

### 1. Firebase Project Setup

#### Create a Firebase Project
1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Click "Create a new project" or select an existing one
3. Enable Firestore Database (optional, for future features)
4. Enable Cloud Messaging in the APIs

#### Create Service Account
1. In Firebase Console, go to **Project Settings** (gear icon)
2. Navigate to **Service Accounts** tab
3. Click **Generate New Private Key**
4. Save the JSON file securely
   - Example filename: `firebase-service-account.json`
   - Save location: `/Users/vigneshangamuthu/Desktop/Demo/qr_attendance/backend/firebase-service-account.json`

### 2. Backend Configuration

#### Install Firebase Admin SDK
```bash
cd /Users/vigneshangamuthu/Desktop/Demo/qr_attendance/backend
npm install
```

#### Set Environment Variable
Create a `.env` file in the backend directory:
```bash
cp .env.example .env
```

Edit `.env` and add:
```
FIREBASE_CREDENTIALS=/Users/vigneshangamuthu/Desktop/Demo/qr_attendance/backend/firebase-service-account.json
```

#### Update Database Schema
Run the updated schema to create `device_tokens` table:
```bash
psql your_database < schema.sql
```

### 3. Android Configuration

#### Update google-services.json
1. In Firebase Console, go to **Project Settings**
2. Download the `google-services.json` file
3. Place it in `mobile_app/android/app/` directory

#### Enable Firebase Messaging in Android
The configuration is automatically handled by Flutter's Firebase integration.

### 4. iOS Configuration

#### Update GoogleService-Info.plist
1. In Firebase Console, go to **Project Settings**
2. Download the `GoogleService-Info.plist` file
3. Open XCode: `mobile_app/ios/Runner.xcworkspace`
4. Right-click on "Runner" folder → "Add Files to Runner"
5. Select `GoogleService-Info.plist`
6. Enable the "Copy items if needed" checkbox

#### Update iOS Capabilities
1. In XCode, select "Runner" project
2. Select "Runner" target
3. Go to "Signing & Capabilities"
4. Click "+ Capability"
5. Add "Push Notifications"
6. Add "Background Modes"
   - Check: "Remote notifications"

### 5. Flutter App Setup

#### Install Dependencies
```bash
cd /Users/vigneshangamuthu/Desktop/Demo/qr_attendance/mobile_app
flutter pub get
```

The app is already configured in `main.dart` to:
- Initialize Firebase on startup
- Request notification permissions
- Register device tokens

### 6. Testing Push Notifications

#### Test Backend Endpoint
```bash
curl -X POST http://localhost:3000/api/notifications/register-token \
  -H "Content-Type: application/json" \
  -d '{
    "deviceToken": "test-token-12345",
    "deviceName": "Test Device",
    "studentId": 2
  }'
```

#### Test Session Notification
When you start a session:
```bash
curl -X POST http://localhost:3000/api/sessions/1/start
```

The response should include notification details:
```json
{
  "success": true,
  "sessionId": "1",
  "qrImageUrl": "data:image/png;base64...",
  "expiresAt": "2025-01-05T...",
  "notification": {
    "success": true,
    "sentCount": 3,
    "failedCount": 0,
    "message": "Sent to 3/3 devices"
  }
}
```

## File Structure

```
backend/
  ├── services/
  │   └── notification.service.js    # FCM service
  ├── routes/
  │   └── notifications.routes.js    # Token registration endpoint
  ├── controllers/
  │   └── session.controller.js      # Updated with notifications
  ├── schema.sql                     # Updated with device_tokens table
  ├── .env.example                   # Environment template
  └── index.js                       # Updated with Firebase init

mobile_app/
  ├── lib/
  │   ├── services/
  │   │   ├── fcm_service.dart       # Firebase Cloud Messaging service
  │   │   └── api_service.dart       # Updated with token registration
  │   ├── main.dart                  # Updated with FCM initialization
  │   └── pubspec.yaml               # Updated with Firebase dependencies
  └── android/app/
      └── google-services.json       # Firebase config (add manually)
```

## Environment Variables

### Backend (.env)
- `FIREBASE_CREDENTIALS`: Path to Firebase service account JSON file
- `PORT`: Server port (default: 3000)
- `NODE_ENV`: Environment (development/production)

## Troubleshooting

### Notifications not received?

1. **Check Firebase credentials path**: Ensure `.env` has correct path to service account JSON
2. **Verify device token**: Check `device_tokens` table in database
3. **Check batch_id**: Ensure student is in the same batch as session
4. **Review logs**: Check backend console for FCM errors

### "Firebase not initialized" warning?

- Ensure `.env` file exists with `FIREBASE_CREDENTIALS` set
- Restart backend server after adding credentials

### iOS not receiving notifications?

1. Verify `GoogleService-Info.plist` is in XCode project
2. Check "Push Notifications" capability in XCode
3. Ensure APNs certificate is configured in Firebase Console

### Android not receiving notifications?

1. Verify `google-services.json` is in `android/app/`
2. Run `flutter clean && flutter pub get && flutter run`

## API Endpoints

### Register Device Token
```
POST /api/notifications/register-token
Body: {
  "deviceToken": "FCM_TOKEN",
  "deviceName": "Device Name",
  "studentId": 2
}
Response: { "success": true, "message": "..." }
```

### Start Session (Sends Notifications)
```
POST /api/sessions/:sessionId/start
Response: {
  "success": true,
  "notification": {
    "sentCount": 3,
    "failedCount": 0
  }
}
```

## Security Considerations

1. **Service Account Key**: 
   - Store in `.env` file (not in version control)
   - Add `.env` to `.gitignore`
   - Never commit `firebase-service-account.json` to git

2. **Device Tokens**:
   - Tokens are stored in database
   - Invalid tokens are auto-removed after failed sends

3. **Student Privacy**:
   - Only students in the same batch receive session notifications
   - Tokens are associated with student IDs

## Future Enhancements

1. **Silent Notifications**: Send without sound/vibration
2. **Deep Linking**: Click notification to open specific screen
3. **Notification History**: Store notification logs
4. **User Preferences**: Allow students to opt-out of notifications
5. **Rich Media**: Send images/icons with notifications
6. **Scheduled Notifications**: Send at specific times

## Support

For issues with Firebase setup, visit:
- Firebase Documentation: https://firebase.google.com/docs
- Flutter Firebase Plugin: https://firebase.flutter.dev/
- Firebase Admin SDK: https://firebase.google.com/docs/admin/setup

