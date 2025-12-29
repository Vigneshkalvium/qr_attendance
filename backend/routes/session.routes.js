import { Router } from 'express';
import { getSessionDetails, startSessionAndGenerateQR } from '../controllers/session.controller.js';

const router = Router();

// Get session details
router.get('/:sessionId', async (req, res) => {
  try {
    const { sessionId } = req.params;
    const session = await getSessionDetails(sessionId);
    if (!session) return res.status(404).json({ success: false, message: 'Session not found' });
    res.json({ success: true, session });
  } catch (err) {
    console.error('GET /:sessionId error', err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

// Initiate session and generate QR
router.post('/:sessionId/start', async (req, res) => {
  try {
    const { sessionId } = req.params;
    const result = await startSessionAndGenerateQR(sessionId);
    res.json(result);
  } catch (err) {
    console.error('POST /:sessionId/start error', err);
    res.status(500).json({ success: false, message: 'Server error' });
  }
});

export default router;
