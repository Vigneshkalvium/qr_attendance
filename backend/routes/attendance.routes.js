import { Router } from 'express';
import { markAttendance } from '../controllers/attendance.controller.js';

const router = Router();

router.post('/scan', markAttendance);

export default router;
