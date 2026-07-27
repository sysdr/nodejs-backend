const client = require('prom-client');

const register = new client.Registry();
client.collectDefaultMetrics({ register });

const httpRequestsTotal = new client.Counter({
  name: 'http_requests_total',
  help: 'Total HTTP requests',
  labelNames: ['method', 'route', 'status'],
  registers: [register],
});

const httpRequestDuration = new client.Histogram({
  name: 'http_request_duration_seconds',
  help: 'HTTP request duration in seconds',
  labelNames: ['method', 'route'],
  buckets: [0.01, 0.05, 0.1, 0.5, 1, 2, 5],
  registers: [register],
});

const transactionsCreated = new client.Counter({
  name: 'transactions_created_total',
  help: 'Total transactions created',
  registers: [register],
});

const idempotentHits = new client.Counter({
  name: 'idempotent_hits_total',
  help: 'Total idempotent cache hits (duplicate requests)',
  registers: [register],
});

const dbQueryDuration = new client.Histogram({
  name: 'db_query_duration_seconds',
  help: 'Database query duration in seconds',
  labelNames: ['query_type'],
  buckets: [0.001, 0.005, 0.01, 0.05, 0.1, 0.5, 1],
  registers: [register],
});

const activeConnections = new client.Gauge({
  name: 'active_db_connections',
  help: 'Number of active database connections',
  registers: [register],
});

module.exports = {
  register,
  httpRequestsTotal,
  httpRequestDuration,
  transactionsCreated,
  idempotentHits,
  dbQueryDuration,
  activeConnections,
};
