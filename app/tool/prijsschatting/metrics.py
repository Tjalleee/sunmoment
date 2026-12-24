"""Accuracy measures, per hour and per day (local day)."""

from __future__ import annotations

import numpy as np
import pandas as pd


def scores(y: np.ndarray, p: np.ndarray, days: np.ndarray | None = None) -> dict:
    """MAE, RMSE, correlation, share within 10 EUR/MWh, bias, the overlap
    of each day's 3 cheapest hours, and how well negative hours are hit
    (recall and precision)."""
    y = np.asarray(y, dtype=float)
    p = np.asarray(p, dtype=float)
    ok = ~(np.isnan(y) | np.isnan(p))
    y, p = y[ok], p[ok]
    if len(y) == 0:
        return {"n": 0}
    e = p - y
    out = {
        "n": int(len(y)),
        "mae": float(np.mean(np.abs(e))),
        "rmse": float(np.sqrt(np.mean(e ** 2))),
        "bias": float(np.mean(e)),
        "r": float(np.corrcoef(y, p)[0, 1]) if np.std(y) > 0 and np.std(p) > 0 else float("nan"),
        "within10": float(np.mean(np.abs(e) <= 10)),
    }
    neg_y, neg_p = y < 0, p < 0
    out["neg_n"] = int(neg_y.sum())
    out["neg_recall"] = float((neg_y & neg_p).sum() / neg_y.sum()) if neg_y.any() else float("nan")
    out["neg_precision"] = float((neg_y & neg_p).sum() / neg_p.sum()) if neg_p.any() else float("nan")
    if days is not None:
        d = np.asarray(days)[ok]
        out["cheap3"] = cheapest_overlap(y, p, d)
    return out


def cheapest_overlap(y, p, days, k: int = 3) -> float:
    """Mean share (0..1) of each day's k cheapest real hours that are also
    among the k cheapest estimated hours. Days with fewer than 20 hours
    are left out."""
    df = pd.DataFrame({"y": y, "p": p, "d": days})
    vals = []
    for _, g in df.groupby("d"):
        if len(g) < 20:
            continue
        a = set(g["y"].nsmallest(k).index)
        b = set(g["p"].nsmallest(k).index)
        vals.append(len(a & b) / k)
    return float(np.mean(vals)) if vals else float("nan")


def fmt_row(name: str, s: dict) -> str:
    if not s.get("n"):
        return f"| {name} | – | – | – | – | – | – | – |"
    neg = "–" if np.isnan(s.get("neg_recall", np.nan)) else f"{100 * s['neg_recall']:.0f}%"
    return (f"| {name} | {s['mae']:.1f} | {s['rmse']:.1f} | {s['r']:.3f} | "
            f"{100 * s['within10']:.0f}% | {100 * s.get('cheap3', float('nan')):.0f}% | "
            f"{neg} | {s['bias']:+.1f} |")


HEADER = ("| Methode | MAE | RMSE | r | ≤ €10 | 3 goedkoopste | negatief geraakt | bias |\n"
          "|---|---|---|---|---|---|---|---|")
