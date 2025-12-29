import React, { useEffect, useRef, useState } from 'react'

const API_BASE = 'http://localhost:3000/api'

export default function SessionDetails({ sessionId }) {
  const [details, setDetails] = useState(null)
  const [loading, setLoading] = useState(false)
  const [error, setError] = useState('')
  const [qr, setQr] = useState({ url: '', expiresAt: '' })
  const intervalRef = useRef(null)

  async function fetchDetails() {
    try {
      setError('')
      const res = await fetch(`${API_BASE}/sessions/${sessionId}`)
      const data = await res.json()
      if (!data.success) throw new Error(data.message || 'Failed to fetch')
      setDetails(data.session)
    } catch (e) {
      setError(e.message)
    }
  }

  async function initiate() {
    try {
      setLoading(true)
      setError('')
      const res = await fetch(`${API_BASE}/sessions/${sessionId}/start`, {
        method: 'POST'
      })
      const data = await res.json()
      if (!data.success) throw new Error(data.message || 'Failed to start')
      setQr({ url: data.qrImageUrl, expiresAt: data.expiresAt })
      // Refresh local details (status should be LIVE)
      await fetchDetails()
      // Start auto-refresh every 5s
      if (intervalRef.current) clearInterval(intervalRef.current)
      intervalRef.current = setInterval(refreshQr, 5000)
    } catch (e) {
      setError(e.message)
    } finally {
      setLoading(false)
    }
  }

  async function refreshQr() {
    try {
      const res = await fetch(`${API_BASE}/sessions/${sessionId}/start`, { method: 'POST' })
      const data = await res.json()
      if (data.success) {
        setQr({ url: data.qrImageUrl, expiresAt: data.expiresAt })
      }
    } catch (e) {
      // ignore transient errors
    }
  }

  useEffect(() => {
    fetchDetails()
    return () => {
      if (intervalRef.current) clearInterval(intervalRef.current)
    }
  }, [sessionId])

  const isLive = details?.status === 'LIVE'

  return (
    <div style={{ border: '1px solid #ddd', padding: 16, borderRadius: 8 }}>
      <h3>Session Details</h3>
      {error && <div style={{ color: 'red' }}>Error: {error}</div>}
      {!details ? (
        <div>Loading session...</div>
      ) : (
        <div style={{ display: 'grid', gap: 8 }}>
          <div><b>Session ID:</b> {details.id}</div>
          <div><b>Batch ID:</b> {details.batch_id}</div>
          <div><b>Status:</b> {details.status}</div>

          <button onClick={initiate} disabled={loading || isLive} style={{ width: 200 }}>
            {isLive ? 'Session LIVE' : 'Initiate Session'}
          </button>

          {qr.url && (
            <div style={{ marginTop: 16 }}>
              <img src={qr.url} alt="QR" style={{ width: 240, height: 240 }} />
              <div>Scan this QR to mark attendance</div>
              <div style={{ fontSize: 12, color: '#555' }}>Expires at: {qr.expiresAt}</div>
            </div>
          )}
        </div>
      )}
    </div>
  )
}
