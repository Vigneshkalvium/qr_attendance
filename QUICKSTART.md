# Quick Start Guide

## 🚀 Start All Services

### Terminal 1 - Backend
```bash
cd backend
npm start
```
Expected output:
```
Backend listening on http://localhost:3000
✅ DB connected at ...
```

### Terminal 2 - Frontend (Trainer Web)
```bash
cd frontend
npm run dev
```
Expected output:
```
VITE v5.x.x  ready in xxx ms
➜  Local:   http://localhost:5173/
```

### Terminal 3 - Mobile App (Student)
```bash
cd mobile_app
flutter run
```
Choose device (Android emulator or iOS simulator)

## 📱 Testing the Flow

### Step 1: Trainer Initiates Session
1. Open browser: `http://localhost:5173`
2. You'll see:
   - Session ID: 1
   - Batch ID: 101
   - Status: SCHEDULED
3. Click **"Initiate Session"**
4. QR code appears (refreshes every 5s)

### Step 2: Student Marks Attendance
1. Open mobile app
2. You'll see:
   - Student ID: 2 (Alice Student)
   - Session details
   - Status: LIVE
3. Click **"Mark Attendance"**
4. Camera opens
5. Point camera at QR code on web screen
6. ✅ Success message appears
7. App returns to home screen

### Step 3: Verify in Database
```bash
psql postgresql://local_user:local_password@localhost:5432/demo_db -c "SELECT * FROM attendance;"
```

You should see:
```
 id | student_id | session_id |         marked_at          
----+------------+------------+----------------------------
  1 |          2 |          1 | 2025-12-29 ...
```

## 🔍 Console Logs to Watch

### Backend Console
- Every API request
- Transaction BEGIN/COMMIT
- Validation steps
- QR token generation
- Attendance marking

### Mobile Console (in IDE)
- QR scan events
- Payload parsing
- API calls
- Success/error responses

## 🧪 Test Different Scenarios

### Test 1: Wrong Batch Student
Change `studentId` in `mobile_app/lib/screens/student_home_screen.dart` to a student from different batch.
Expected: "Student does not belong to this session batch"

### Test 2: Expired QR Token
Wait > 5 seconds after QR appears, then scan.
Expected: "QR token expired"

### Test 3: Duplicate Attendance
Scan same QR twice.
Expected: "Attendance already marked for this session"

### Test 4: Session Not Live
Stop refreshing QR on web (backend marks session CLOSED).
Expected: "Session is CLOSED, not LIVE"

## 📊 Database Queries

### View all users
```bash
psql postgresql://local_user:local_password@localhost:5432/demo_db -c "SELECT * FROM users;"
```

### View sessions
```bash
psql postgresql://local_user:local_password@localhost:5432/demo_db -c "SELECT * FROM sessions;"
```

### View attendance records
```bash
psql postgresql://local_user:local_password@localhost:5432/demo_db -c "SELECT a.id, u.name as student_name, s.id as session_id, a.marked_at FROM attendance a JOIN users u ON a.student_id = u.id JOIN sessions s ON a.session_id = s.id;"
```

## 🔧 Troubleshooting

### Mobile app can't connect to backend

**Android Emulator:**
- Use `http://10.0.2.2:3000/api` in `api_service.dart`

**iOS Simulator:**
- Use `http://localhost:3000/api`

**Physical Device:**
1. Find your computer's local IP:
   ```bash
   ifconfig | grep "inet " | grep -v 127.0.0.1
   ```
2. Use `http://<YOUR_IP>:3000/api` in `api_service.dart`

### QR Scanner not working
- Grant camera permissions when prompted
- Ensure good lighting
- Hold phone steady

### Database errors
- Ensure PostgreSQL is running
- Check connection string in `backend/db/connection.js`
- Verify tables exist:
  ```bash
  psql postgresql://local_user:local_password@localhost:5432/demo_db -c "\dt"
  ```

## 🎯 Expected Behavior

✅ Trainer clicks "Initiate Session" → QR appears  
✅ QR refreshes every 5 seconds with new token  
✅ Student scans QR → Attendance marked  
✅ Duplicate scan rejected  
✅ Wrong batch rejected  
✅ Expired token rejected  
✅ All actions logged to console  
✅ Transaction rollback on any error  

## 📝 Demo Users

| Student ID | Name | Batch |
|------------|------|-------|
| 2 | Alice Student | 101 |
| 3 | Bob Student | 101 |
| 4 | Charlie Student | 101 |

Change `studentId` in mobile app to test with different students!
