import React from 'react'
import SessionDetails from './pages/SessionDetails.jsx'

export default function App() {
  // For demo, use sessionId = 1
  const sessionId = 4
  return (
    <div style={{ padding: 16, fontFamily: 'sans-serif' }}>
      <h2>QR Attendance Demo</h2>
      <SessionDetails sessionId={sessionId} />
    </div>
  )
}
