const supertest = require('supertest');
const { app } = require('../src/server');
const { pool } = require('../src/db');

let request;

beforeAll(async () => {
  request = supertest(app);
  await pool.query(`
    CREATE TABLE IF NOT EXISTS transactions (
      id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
      idempotency_key VARCHAR(255) UNIQUE NOT NULL,
      amount NUMERIC(10, 2) NOT NULL,
      currency VARCHAR(3) NOT NULL,
      status VARCHAR(50) DEFAULT 'pending',
      created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
    )
  `);
});

afterAll(async () => {
  await pool.query("DELETE FROM transactions WHERE idempotency_key LIKE 'test-%'");
  await pool.end();
});

describe('POST /api/transactions', () => {
  test('creates a new transaction with idempotency key', async () => {
    const key = `test-${Date.now()}-1`;
    const res = await request
      .post('/api/transactions')
      .set('Idempotency-Key', key)
      .send({ amount: 50.00, currency: 'USD' });
    expect(res.status).toBe(201);
    expect(res.body.idempotency_key).toBe(key);
    expect(parseFloat(res.body.amount)).toBe(50.00);
  });

  test('returns existing transaction on duplicate idempotency key', async () => {
    const key = `test-${Date.now()}-2`;
    const first = await request
      .post('/api/transactions')
      .set('Idempotency-Key', key)
      .send({ amount: 75.00, currency: 'EUR' });
    expect(first.status).toBe(201);

    const second = await request
      .post('/api/transactions')
      .set('Idempotency-Key', key)
      .send({ amount: 75.00, currency: 'EUR' });
    expect(second.status).toBe(200);
    expect(second.body.id).toBe(first.body.id);
  });

  test('rejects request without idempotency key', async () => {
    const res = await request
      .post('/api/transactions')
      .send({ amount: 10.00, currency: 'GBP' });
    expect(res.status).toBe(400);
    expect(res.body.error).toMatch(/Idempotency-Key/);
  });

  test('rejects request with missing fields', async () => {
    const res = await request
      .post('/api/transactions')
      .set('Idempotency-Key', `test-${Date.now()}-3`)
      .send({});
    expect(res.status).toBe(400);
  });
});

describe('GET /api/transactions', () => {
  test('returns a list of transactions', async () => {
    const res = await request.get('/api/transactions');
    expect(res.status).toBe(200);
    expect(Array.isArray(res.body)).toBe(true);
  });
});

describe('GET /api/health', () => {
  test('returns healthy status', async () => {
    const res = await request.get('/api/health');
    expect(res.status).toBe(200);
    expect(res.body.status).toBe('healthy');
  });
});
