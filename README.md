# ops-glass

Static snapshot of the memecoin demo ops dashboard.

- **Sample data only** — not live trading
- Serves `index.html` + frozen `api/live.json`
- No secrets, no real orders, no PC launcher

Local preview:

```bash
python3 -m http.server 8765 --bind 127.0.0.1
```

Open http://127.0.0.1:8765/
