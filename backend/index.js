import express from 'express';
import cors from 'cors';
import sessionRouter from './routes/session.routes.js';
import attendanceRouter from './routes/attendance.routes.js';

const app = express();
const PORT = process.env.PORT || 3000;

app.use(cors({ origin: '*'}));
app.use(express.json());

app.get('/api/health', (req, res) => {
  res.json({ ok: true, ts: new Date().toISOString() });
});

app.use('/api/sessions', sessionRouter);
app.use('/api/attendance', attendanceRouter);

app.listen(PORT, () => {
  console.log(`Backend listening on http://localhost:${PORT}`);
});
