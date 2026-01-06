import { Router } from 'express';
import { registerDeviceToken } from '../services/notification.service.js';

const router = Router();

/**
 * Register device token for push notifications
 * POST /api/notifications/register-token
 * Body: { deviceToken, deviceName, studentId }
 */
router.post('/register-token', async (req, res) => {
  try {
    const { deviceToken, deviceName, studentId } = req.body;

    if (!deviceToken || !studentId) {
      return res.status(400).json({
        success: false,
        message: 'deviceToken and studentId are required'
      });
    }

    const result = await registerDeviceToken(studentId, deviceToken, deviceName);

    if (result) {
      return res.json({
        success: true,
        message: 'Device token registered successfully'
      });
    } else {
      return res.status(500).json({
        success: false,
        message: 'Failed to register device token'
      });
    }
  } catch (error) {
    console.error('POST /register-token error', error);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

export default router;
