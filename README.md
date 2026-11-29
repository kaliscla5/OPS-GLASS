# Ops glass

Dashboard PAPER (démo memecoin) — **pas d’ordres réels**.

Label UI : **PAPER live · pas réel** · `REAL_ORDERS=no` · Phase 9 off.

## Auto-refresh hébergé

L’UI poll toutes les ~1,5 s :

1. **GitHub raw** (hébergé / apps) — branche **`live`** :
   `https://raw.githubusercontent.com/kaliscla5/OPS-GLASS/live/api/live.json?t=…`
2. **Fallback local** : `/api/live.json?t=…` (serve local)

Le PC pousse `api/live.json` sur la branche **`live`** après chaque refresh `demo_state` — **pas besoin de republish** l’app pour mettre à jour les chiffres PAPER.

## Données

- Source PC : `E:\artémis\bot-pc\logs\demo_state.json` (+ queue `demo.log`)
- Payload : `api/live.json` (PAPER only)
- UI : `index.html`

## Rafraîchir les chiffres (PC)

```bat
python E:\artémis\ops-glass\refresh_live_from_demo_state.py
```

Puis commit / push `api/live.json` vers la branche **`live`**. Lecture seule. Ne démarre rien. Ne lit pas `.env`.

## Publish

Ne pas `publish-app` depuis le worker PC self-hosted. Republish cloud seulement quand `index.html` / shell UI change — pas pour chaque snapshot PAPER.
