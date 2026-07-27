const express = require('express');
const path = require('path');
const routes = require('./routes');
const metrics = require('./metrics');

const app = express();
const PORT = process.env.PORT || 3000;

app.use(express.json());

app.use((req, res, next) => {
  const end = metrics.httpRequestDuration.startTimer({ method: req.method, route: req.path });
  res.on('finish', () => {
    end();
    metrics.httpRequestsTotal.inc({ method: req.method, route: req.path, status: res.statusCode });
  });
  next();
});

app.use('/api', routes);

app.get('/metrics', async (_req, res) => {
  res.set('Content-Type', metrics.register.contentType);
  res.end(await metrics.register.metrics());
});

app.use(express.static(path.join(__dirname, '..', 'public')));

app.get('/', (_req, res) => {
  res.sendFile(path.join(__dirname, '..', 'public', 'dashboard.html'));
});

let server;
if (require.main === module) {
  server = app.listen(PORT, () => {
    console.log(`Server running on http://localhost:${PORT}`);
    console.log(`Dashboard: http://localhost:${PORT}/`);
    console.log(`Metrics:   http://localhost:${PORT}/metrics`);
  });
}

module.exports = { app, server };
