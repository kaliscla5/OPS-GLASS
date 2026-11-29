#!/usr/bin/env python3
"""Lecture seule: demo_state.json (+ queue demo.log) -> api/live.json.

Contraintes: ne démarre rien, ne lit pas .env/secrets, REAL_ORDERS=no, Phase 9 off.
"""
from __future__ import annotations

import json
import datetime
from pathlib import Path

DEMO_STATE = Path(r"E:\artémis\bot-pc\logs\demo_state.json")
DEMO_LOG = Path(r"E:\artémis\bot-pc\logs\demo.log")
OUTS = [
    Path(r"E:\artémis\ops-glass\api\live.json"),
    Path(
        r"C:\Users\kalis\AppData\Local\Cursor\AgentStores"
        r"\cursor_agent_stores\bc-01a20ce2-c7a1-7be1-ade0-5ded27ac35c0"
        r"\files\artifacts\ops-glass\api\live.json"
    ),
]


def fmt_usd(x: float, signed: bool = False) -> str:
    s = f"{abs(x):,.2f}".replace(",", " ")
    if signed:
        return ("+" if x >= 0 else "-") + s + " USD"
    return s


def fmt_spent(x: float) -> str:
    whole = int(round(x))
    return f"{whole:,}".replace(",", " ") + " USD (sans plafond)"


def journal_from_log(n: int = 8) -> list[str]:
    if not DEMO_LOG.exists():
        return []
    text = DEMO_LOG.read_text(encoding="utf-8", errors="replace")
    lines = [ln.strip() for ln in text.splitlines() if ln.strip()]
    skip = ("api_key", "secret", "token=", "authorization", ".env")
    picked: list[str] = []
    for ln in reversed(lines):
        low = ln.lower()
        if any(s in low for s in skip):
            continue
        msg = ln
        for marker in (" INFO ", " WARNING ", " ERROR ", " DEBUG "):
            if marker in ln:
                msg = ln.split(marker, 1)[-1].strip()
                break
        if len(msg) < 8:
            continue
        # Prefer ops-facing lines
        if msg.startswith("Score obs ") and len(picked) >= 3:
            continue
        picked.append(msg[:220])
        if len(picked) >= n:
            break
    return list(reversed(picked))


def build() -> dict:
    st = DEMO_STATE.stat()
    mtime_iso = datetime.datetime.fromtimestamp(st.st_mtime).astimezone().isoformat(
        timespec="seconds"
    )
    with DEMO_STATE.open(encoding="utf-8") as f:
        d = json.load(f)

    sol_n = d["sol_lamports"] / 1e9
    sol_usd = float(d.get("sol_usd") or 0)
    spent = float(d.get("spent_usd") or 0)
    positions = d.get("positions") or []
    closed = d.get("closed") or []

    pos_out = []
    exposure = 0.0
    pnl_open = 0.0
    for pos in positions:
        size = float(pos.get("size_usd") or 0)
        exposure += size
        entry = float(pos.get("entry_price") or 0)
        last = float(pos.get("last_price") or 0)
        pnl = size * (last / entry - 1.0) if entry > 0 and last > 0 else 0.0
        pnl_open += pnl
        edge = pos.get("demo_edge") or {}
        p_ia = edge.get("p") if isinstance(edge, dict) else None
        pos_out.append(
            {
                "symbol": pos.get("symbol") or "?",
                "pnl": fmt_usd(pnl, signed=True),
                "klass": "pos" if pnl >= 0 else "neg",
                "size": size,
                "entry": entry,
                "p": p_ia,
            }
        )

    closed_out = []
    for t in reversed(closed[-8:]):
        closed_out.append(
            {
                "symbol": t.get("symbol") or "?",
                "reason": t.get("reason") or "?",
                "size": float(t.get("size_usd") or 0),
            }
        )

    journal = journal_from_log()
    if not journal:
        journal = [
            f"Solde du compte: {sol_n:.4f} SOL ({sol_usd:.2f} USD). Réserve de frais 0.05 SOL.",
            f"PAPER live · {len(positions)} ouvertes · {len(closed)} fermés · spent {spent:.0f} USD",
            "REAL_ORDERS=no · Phase 9 off",
        ]

    return {
        "ok": True,
        "mode": "demo",
        "label": "PAPER live · pas réel",
        "source": str(DEMO_STATE),
        "mtime": mtime_iso,
        "ts": st.st_mtime,
        "real_orders": "no",
        "phase9": "off",
        "cap": f"{sol_usd:.2f} USD",
        "sol": f"{sol_n:.4f} SOL",
        "sol_n": f"{sol_n:.4f}",
        "spent": fmt_spent(spent),
        "spent_n": spent,
        "lifetime_spent_usd": float(d.get("lifetime_spent_usd") or spent),
        "exposure": f"{exposure:.2f} USD",
        "remain": "illimité",
        "pnl": fmt_usd(pnl_open, signed=True),
        "pnl_klass": "pos" if pnl_open >= 0 else "neg",
        "n_pos": len(positions),
        "n_closed": len(closed),
        "positions": pos_out,
        "closed": closed_out,
        "journal": journal,
        "refresh": {
            "how": (
                "Re-lire bot-pc/logs/demo_state.json (lecture seule) et "
                "réécrire ops-glass/api/live.json. Ne pas démarrer le bot. Ne pas lire .env."
            ),
            "command": "python E:\\artémis\\ops-glass\\refresh_live_from_demo_state.py",
            "poll_ui": "index.html fetch /api/live.json toutes les 1,5 s",
        },
    }


def main() -> None:
    payload = build()
    raw = json.dumps(payload, ensure_ascii=False, indent=2) + "\n"
    for out in OUTS:
        out.parent.mkdir(parents=True, exist_ok=True)
        out.write_text(raw, encoding="utf-8")
        print("WROTE", out)
    print(
        "SUMMARY",
        payload["spent"],
        payload["sol"],
        "pos",
        payload["n_pos"],
        "closed",
        payload["n_closed"],
        "mtime",
        payload["mtime"],
    )


if __name__ == "__main__":
    main()
