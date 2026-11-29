# Ops glass

Dashboard PAPER (démo memecoin) — **pas d’ordres réels**.

Label UI : **PAPER live · pas réel** · `REAL_ORDERS=no` · Phase 9 off.

## Données

- Source PC : `E:\artémis\bot-pc\logs\demo_state.json` (+ queue `demo.log`)
- Payload servi : `api/live.json`
- UI : `index.html` poll ~1,5 s — préfère `raw.githubusercontent.com/.../live/api/live.json`, sinon `/api/live.json`

## Rafraîchir (manuel)

```bat
python E:\artémis\ops-glass\refresh_live_from_demo_state.py
```

Lecture seule. Ne démarre rien. Ne lit pas `.env`.

## Feed autonome (PC)

Branche dédiée **`live`** (pas `main`) — push fréquent safe.

```bat
powershell -NoProfile -ExecutionPolicy Bypass -File E:\artémis\ops-glass\autonomous_feed.ps1
```

Scheduled Task Windows : `ops-glass-paper-feed` · toutes les ~1 min.

Le tick : refresh lecture seule → miroir Project store → commit **uniquement** `api/live.json` → `git push origin live`.

Jamais : bot start, `.env`, `REAL_ORDERS`, `publish-app`, Phase 9.

## Publish

Ne pas `publish-app` depuis le worker PC self-hosted. Après un changement d’`index.html` / README, un run cloud peut republier une fois ; les chiffres suivent ensuite le feed `live` via GitHub raw.
