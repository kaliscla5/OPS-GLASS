# Ops glass

Dashboard PAPER (démo memecoin) — **pas d’ordres réels**.

Label UI : **PAPER live · pas réel** · `REAL_ORDERS=no` · Phase 9 off.

## Snapshot hébergé (important)

L’app publiée sur apps.grok.bot **ne peut pas** interroger le PC en continu. Ce que vous voyez en ligne est un **snapshot** des vrais chiffres PAPER (`demo_state`) au moment du dernier republish — pas un flux live.

Pour rafraîchir les chiffres hébergés : relire `demo_state` sur le PC → réécrire `api/live.json` → commit / push / republish.

Un suivi vraiment continu demanderait un bridge (PC → hébergeur). Pas construit ici — demander avant d’en faire un.

## Données

- Source PC : `E:\artémis\bot-pc\logs\demo_state.json` (+ queue `demo.log`)
- Payload servi : `api/live.json` (chiffres PAPER réels au snapshot, pas un faux sample)
- UI : `index.html` poll `/api/live.json` toutes les ~1,5 s (utile en local ; en hébergé, le JSON est figé jusqu’au prochain republish)

## Rafraîchir les chiffres (PC)

```bat
python E:\artémis\ops-glass\refresh_live_from_demo_state.py
```

Lecture seule. Ne démarre rien. Ne lit pas `.env`.

## Publish

Ne pas `publish-app` depuis le worker PC self-hosted. Copier `index.html` + `api/live.json` (+ README) vers le repo cloud `kaliscla5/OPS-GLASS` puis republish depuis un run cloud sur ce repo.
