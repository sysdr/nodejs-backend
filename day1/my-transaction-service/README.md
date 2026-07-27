# Day 1 — Transaction API

Express service that accepts `POST /transactions`, tracks live metrics, and
serves a dashboard at `/`.

Parent directory keeps only `setup.sh`. All project files live here.

## Quick start

```bash
# from parent day1/
bash setup.sh

# from this directory
./scripts/start.sh
./scripts/demo.sh
# open http://127.0.0.1:3000/
./scripts/stop.sh
./cleanup.sh
```

## Files

- `cleanup.sh`: Stop services, prune Docker, remove caches/`node_modules`/`venv`
- `.gitignore`: Ignore rules for Node/Python/temp/cache files
- `scripts/`: start, stop, demo, cleanup helpers
- `src/server.js`: API + metrics
- `public/dashboard.html`: live metrics dashboard
- `tests/test_api.sh`: API tests

## Endpoints

| Method | Path            | Description        |
|--------|-----------------|--------------------|
| GET    | `/`             | Metrics dashboard  |
| GET    | `/health`       | Liveness           |
| GET    | `/metrics`      | JSON metrics       |
| POST   | `/transactions` | Create transaction |
