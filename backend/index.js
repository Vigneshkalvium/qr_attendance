import express from 'express';
import cors from 'cors';
import 'dotenv/config';
import sessionRouter from './routes/session.routes.js';
import attendanceRouter from './routes/attendance.routes.js';
import notificationsRouter from './routes/notifications.routes.js';
import { initializeFirebase } from './services/notification.service.js';

const app = express();
const PORT = process.env.PORT || 3000;

// Initialize Firebase for push notifications
try {
  await initializeFirebase();
} catch (error) {
  console.warn('⚠️ Firebase initialization skipped. Push notifications will be disabled.');
}

app.use(cors({ origin: '*'}));
app.use(express.json());

app.get('/api/health', (req, res) => {
  res.json({ ok: true, ts: new Date().toISOString() });
});

app.use('/api/sessions', sessionRouter);
app.use('/api/attendance', attendanceRouter);
app.use('/api/notifications', notificationsRouter);

app.listen(PORT, () => {
  console.log(`Backend listening on http://localhost:${PORT}`);
});
