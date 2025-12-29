# QR-based Attendance System Demo

A complete demo system where trainers can initiate sessions and generate rotating QR codes, and students can scan them to mark attendance.

## Tech Stack

- **Frontend (Trainer)**: React + Vite
- **Mobile (Student)**: Flutter
- **Backend**: Node.js + Express
- **Database**: PostgreSQL
- **QR Generation**: qrcode npm package
- **QR Scanning**: mobile_scanner Flutter package

## Setup

### 1. Database Setup

Run the schema to create tables and seed data:

```bash
psql postgresql://local_user:local_password@localhost:5432/demo_db -f backend/schema.sql
```

This creates:
- `users` table with 1 trainer and 3 students (all in batch 101)
- `sessions` table with 1 scheduled session
- `attendance` table for tracking

### 2. Install Dependencies

**Backend:**
```bash
cd backend
npm install
```

**Frontend:**
```bash
cd frontend
npm install
```

**Mobile:**
```bash
cd mobile_app
flutter pub get
```

## Running the Application

### Start Backend (Terminal 1)

```bash
cd backend
npm start
```

Backend runs on `http://localhost:3000`

**API Endpoints:**
- `GET /api/sessions/:sessionId` - Get session details
- `POST /api/sessions/:sessionId/start` - Initiate session & generate QR
- `POST /api/attendance/scan` - Mark attendance with QR token

### Start Frontend (Terminal 2)

```bash
cd frontend
npm run dev
```

Frontend runs on `http://localhost:5173`

### Start Mobile App (Terminal 3)

**For Android Emulator:**
```bash
cd mobile_app
flutter run
```

**For iOS Simulator:**
```bash
cd mobile_app
flutter run
```

**Important:** Update the API baseUrl in `lib/services/api_service.dart`:
- Android Emulator: `http://10.0.2.2:3000/api`
- iOS Simulator: `http://localhost:3000/api`
- Physical Device: `http://<YOUR_LOCAL_IP>:3000/api`

## Usage Flow

### Trainer Side (Web)

1. Open browser at `http://localhost:5173`
2. View session details (Session ID: 1, Batch: 101, Status: SCHEDULED)
3. Click **"Initiate Session"** button
4. QR code appears and auto-refreshes every 5 seconds
5. Each QR encodes:
   ```json
   {
     "sessionId": 1,
     "qrToken": "<random-32-char-hex>"
   }
   ```

### Student Side (Mobile)

1. Open mobile app
2. See session details:
   - Student ID: 2 (Alice Student)
   - Session ID: 1
   - Batch ID: 101
   - Status: LIVE
3. Click **"Mark Attendance"**
4. QR scanner opens
5. Scan the QR from trainer's web screen
6. App extracts payload and calls API:
   ```json
   {
     "studentId": 2,
     "sessionId": 1,
     "qrToken": "<scanned-token>"
   }
   ```
7. Backend validates:
   - Session is LIVE
   - QR token matches
   - Token not expired
   - Student belongs to session batch
   - Attendance not already marked
8. Success message shown
9. Attendance recorded in database

## Console Logging

Every step is logged to console for debugging:

### Backend Logs
```
📥 [Controller] POST /api/sessions/1/start
🚀 [Service] startSession called with sessionId: 1
🔄 Transaction BEGIN
📋 [Service] Fetching session from DB...
✅ [Service] Session fetched
🔑 [Service] Generated qrToken: abc123...
💾 [Service] Updating session status to LIVE...
✅ [Service] Session updated to LIVE
📦 [Service] QR Payload: {"sessionId":1,"qrToken":"abc123..."}
🎨 [Service] Generating QR code image...
✅ [Service] QR code generated
✅ Transaction COMMIT
```

### Mobile Logs
```
📸 [Scanner] QR Code scanned!
📦 [Scanner] Raw QR value: {"sessionId":1,"qrToken":"abc123..."}
🔍 [Scanner] Parsing JSON payload...
✅ [Scanner] Payload parsed successfully
   - Student ID: 2
   - Session ID: 1
   - QR Token: abc123...
📤 [Scanner] Calling mark attendance API...
📥 [Scanner] API Response received:
   - Success: true
   - Message: Attendance marked successfully
   - Attendance ID: 1
✅ [Scanner] Attendance marked successfully!
```

## Database Schema

```sql
users (id, name, role, batch_id)
sessions (id, batch_id, trainer_id, status, current_qr_token, qr_expires_at)
attendance (id, student_id, session_id, marked_at)
```

## Architecture

- QR encodes **only** `sessionId` + `qrToken` (no student/batch data)
- Backend validates everything with transactions
- QR tokens rotate every 5 seconds
- Session states: `SCHEDULED` → `LIVE` → `CLOSED`
- Student must belong to session's batch
- Duplicate attendance prevented

## Test Users

| ID | Name | Role | Batch |
|----|------|------|-------|
| 1 | Jane Mentor | trainer | 101 |
| 2 | Alice Student | student | 101 |
| 3 | Bob Student | student | 101 |
| 4 | Charlie Student | student | 101 |

## Notes

- This is a **demo** system (not production-ready)
- Auth is mocked (users hardcoded)
- QR tokens expire in 5 seconds for demo
- All validation logic uses DB transactions
- Extensive console logging for debugging
