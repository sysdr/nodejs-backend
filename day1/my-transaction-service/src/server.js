// src/server.js — Day 1 Transaction API with live metrics
const express = require('express');
const path = require('path');

const app = express();
const port = Number(process.env.PORT || 3000);

app.use(express.json());
app.use(express.static(path.join(__dirname, '..', 'public')));

const metrics = {
  startedAt: new Date().toISOString(),
  requestsTotal: 0,
  transactionsAccepted: 0,
  transactionsRejected: 0,
  lastTransactionId: null,
  lastAmount: 0,
  lastCurrency: null,
  totalAmountAccepted: 0,
  statusCodes: {},
  recent: [],
};

function bumpStatus(code) {
  const key = String(code);
  metrics.statusCodes[key] = (metrics.statusCodes[key] || 0) + 1;
}

app.use((req, res, next) => {
  metrics.requestsTotal += 1;
  const start = Date.now();
  res.on('finish', () => {
    bumpStatus(res.statusCode);
    metrics.recent.unshift({
      method: req.method,
      path: req.path,
      status: res.statusCode,
      ms: Date.now() - start,
      at: new Date().toISOString(),
    });
    if (metrics.recent.length > 25) metrics.recent.length = 25;
  });
  next();
});

app.get('/health', (_req, res) => {
  res.json({ status: 'ok', uptimeSec: process.uptime() });
});

app.get('/metrics', (_req, res) => {
  res.json({
    ...metrics,
    uptimeSec: Math.round(process.uptime() * 10) / 10,
    acceptanceRate:
      metrics.transactionsAccepted + metrics.transactionsRejected === 0
        ? 0
        : Math.round(
            (100 * metrics.transactionsAccepted) /
              (metrics.transactionsAccepted + metrics.transactionsRejected)
          ),
  });
});

app.post('/transactions', (req, res) => {
  const { amount, currency, description } = req.body || {};

  if (typeof amount !== 'number' || amount <= 0) {
    metrics.transactionsRejected += 1;
    return res.status(400).json({ error: 'Invalid amount. Must be a positive number.' });
  }
  if (typeof currency !== 'string' || currency.length !== 3) {
    metrics.transactionsRejected += 1;
    return res.status(400).json({ error: 'Invalid currency. Must be a 3-letter string (e.g., USD).' });
  }
  if (typeof description !== 'string' || description.length < 5) {
    metrics.transactionsRejected += 1;
    return res.status(400).json({ error: 'Invalid description. Must be at least 5 characters.' });
  }

  const transactionId = `temp-tx-${Date.now()}-${Math.random().toString(36).substring(2, 9)}`;
  metrics.transactionsAccepted += 1;
  metrics.lastTransactionId = transactionId;
  metrics.lastAmount = amount;
  metrics.lastCurrency = currency.toUpperCase();
  metrics.totalAmountAccepted += amount;

  console.log(
    `[${new Date().toISOString()}] Accepted transaction ${transactionId}: ${JSON.stringify(req.body)}`
  );

  res.status(200).json({
    id: transactionId,
    message: 'Transaction request received successfully (not yet persisted).',
    status: 'PENDING',
  });
});

app.listen(port, '127.0.0.1', () => {
  console.log(`[${new Date().toISOString()}] Transaction API listening at http://127.0.0.1:${port}`);
  console.log(`[${new Date().toISOString()}] Dashboard: http://127.0.0.1:${port}/`);
});
