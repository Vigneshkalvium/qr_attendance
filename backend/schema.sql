-- Dummy PostgreSQL schema for QR-based attendance demo

CREATE TABLE IF NOT EXISTS users (
  id SERIAL PRIMARY KEY,
  name TEXT,
  role VARCHAR(20), -- 'trainer' or 'student'
  batch_id INTEGER
);

CREATE TABLE IF NOT EXISTS sessions (
  id SERIAL PRIMARY KEY,
  batch_id INTEGER,
  trainer_id INTEGER,
  status VARCHAR(20), -- SCHEDULED | LIVE | CLOSED
  current_qr_token TEXT,
  qr_expires_at TIMESTAMP
);

CREATE TABLE IF NOT EXISTS attendance (
  id SERIAL PRIMARY KEY,
  student_id INTEGER REFERENCES users(id),
  session_id INTEGER REFERENCES sessions(id),
  marked_at TIMESTAMP DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS device_tokens (
  id SERIAL PRIMARY KEY,
  student_id INTEGER REFERENCES users(id),
  device_token TEXT NOT NULL,
  device_name TEXT,
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW(),
  UNIQUE(student_id, device_token)
);

-- Seed data
-- Insert trainer
INSERT INTO users (name, role, batch_id)
VALUES ('Jane Mentor', 'trainer', 101)
ON CONFLICT DO NOTHING;

-- Insert students
INSERT INTO users (name, role, batch_id)
VALUES 
  ('Alice Student', 'student', 101),
  ('Bob Student', 'student', 101),
  ('Charlie Student', 'student', 101)
ON CONFLICT DO NOTHING;

-- Create one scheduled session for the trainer (assume trainer_id = 1)
INSERT INTO sessions (batch_id, trainer_id, status)
VALUES (101, 1, 'SCHEDULED')
ON CONFLICT DO NOTHING;
