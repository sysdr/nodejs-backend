const { Pool } = require('pg');

const pool = new Pool({
  user: process.env.PGUSER || 'user',
  host: process.env.PGHOST || 'localhost',
  database: process.env.PGDATABASE || 'transactions_db',
  password: process.env.PGPASSWORD || 'password',
  port: parseInt(process.env.PGPORT || '5432', 10),
  max: 10,
  idleTimeoutMillis: 30000,
});

module.exports = { pool };
