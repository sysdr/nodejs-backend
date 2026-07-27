const express = require('express');
const { pool } = require('./db');
const metrics = require('./metrics');

const router = express.Router();

router.post('/transactions', async (req, res) => {
  const idempotencyKey = req.headers['idempotency-key'];
  if (!idempotencyKey) {
    return res.status(400).json({ error: 'Idempotency-Key header is required' });
  }

  const { amount, currency } = req.body;
  if (amount == null || !currency) {
    return res.status(400).json({ error: 'amount and currency are required' });
  }

  const timer = metrics.dbQueryDuration.startTimer({ query_type: 'select' });
  try {
    const existing = await pool.query(
      'SELECT * FROM transactions WHERE idempotency_key = $1',
      [idempotencyKey]
    );
    timer();

    if (existing.rows.length > 0) {
      metrics.idempotentHits.inc();
      return res.status(200).json(existing.rows[0]);
    }

    const insertTimer = metrics.dbQueryDuration.startTimer({ query_type: 'insert' });
    const result = await pool.query(
      `INSERT INTO transactions (idempotency_key, amount, currency, status)
       VALUES ($1, $2, $3, 'completed')
       ON CONFLICT (idempotency_key) DO NOTHING
       RETURNING *`,
      [idempotencyKey, amount, currency]
    );
    insertTimer();

    if (result.rows.length === 0) {
      metrics.idempotentHits.inc();
      const fetched = await pool.query(
        'SELECT * FROM transactions WHERE idempotency_key = $1',
        [idempotencyKey]
      );
      return res.status(200).json(fetched.rows[0]);
    }

    metrics.transactionsCreated.inc();
    return res.status(201).json(result.rows[0]);
  } catch (err) {
    console.error('Transaction error:', err.message);
    return res.status(500).json({ error: 'Internal server error' });
  }
});

router.get('/transactions', async (_req, res) => {
  try {
    const result = await pool.query('SELECT * FROM transactions ORDER BY created_at DESC LIMIT 50');
    res.json(result.rows);
  } catch (err) {
    console.error('List error:', err.message);
    res.status(500).json({ error: 'Internal server error' });
  }
});

router.get('/transactions/:id', async (req, res) => {
  try {
    const result = await pool.query('SELECT * FROM transactions WHERE id = $1', [req.params.id]);
    if (result.rows.length === 0) return res.status(404).json({ error: 'Not found' });
    res.json(result.rows[0]);
  } catch (err) {
    console.error('Get error:', err.message);
    res.status(500).json({ error: 'Internal server error' });
  }
});

router.get('/health', async (_req, res) => {
  try {
    await pool.query('SELECT 1');
    metrics.activeConnections.set(pool.totalCount);
    res.json({ status: 'healthy', db: 'connected', uptime: process.uptime() });
  } catch {
    res.status(503).json({ status: 'unhealthy', db: 'disconnected' });
  }
});

module.exports = router;
