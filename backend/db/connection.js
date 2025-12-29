import pg from 'pg';
const { Pool } = pg;

// Use provided DATABASE_URL or fallback
const connectionString = process.env.DATABASE_URL || 'postgresql://local_user:local_password@localhost:5432/demo_db';

export const pool = new Pool({ connectionString });

// Simple ping on startup in dev
if (process.env.NODE_ENV === 'development') {
  pool
    .query('SELECT NOW() as now')
    .then((r) => console.log('DB connected at', r.rows[0].now))
    .catch((e) => console.warn('DB connect failed', e.message));
}
