"""Effect of the 2025-26 travel policy on F-1 visa issuances, by nationality (Callaway-Sant'Anna).

Method and choices: proposal/policy_results.md.

Writes to data/policy_effect/:
  policy_monthly_effect.csv      effect by policy, month and sample, with 95% intervals (Figure 2)
  policy_actual_vs_expected.csv  actual vs. expected F-1 visas by month (Figure 1)

Usage:
    python policy_model.py
"""

from pathlib import Path

import numpy as np
import pandas as pd

ROOT = Path(__file__).resolve().parents[2]
VISAS = ROOT / "data" / "economic_indicators" / "visa_issuances.csv"
OUT = ROOT / "data" / "policy_effect"

# Countries from the proclamation texts (2025-10669, 2025-23570).
BANS = {
    "jun2025": dict(signal="2025-01", event="2025-06", countries=[  # signal: EO 14161, 2025-01-20
        "Afghanistan", "Burma", "Chad", "Congo, Republic of the", "Equatorial Guinea", "Eritrea",
        "Haiti", "Iran", "Libya", "Somalia", "Sudan", "Yemen",                       # full
        "Burundi", "Cuba", "Laos", "Sierra Leone", "Togo", "Turkmenistan", "Venezuela"]),  # partial
    "jan2026": dict(signal="2025-06", event="2026-01", countries=[  # signal: State cable, 2025-06-14
        "Burkina Faso", "Mali", "Niger", "South Sudan", "Syria",                     # full
        "Angola", "Antigua and Barbuda", "Benin", "Cote d'Ivoire", "Dominica", "Gabon",
        "Gambia, The", "Malawi", "Mauritania", "Nigeria", "Senegal", "Tanzania", "Tonga",
        "Zambia", "Zimbabwe"]),                                                      # partial
}
LIFTED = {"Turkmenistan": "2026-01"}  # F-1 suspension lifted from this month
EXCLUDE = ["China - mainland",  # own visa revocation policy, May 2025
           "*Non-Nationality Based Issuances", "Unknown", "Palestinian Authority Travel Document"]
SAMPLES = {"main": 12, "large_senders": 60}  # minimum F-1 issuances in 2024
SEASON_YEARS = ("2023", "2024")
N_BOOT = 1999


def base_months(signal):
    """The 12 months before the signal."""
    return [str(pd.Period(signal, "M") - k) for k in range(12, 0, -1)]


def load(min_2024):
    """F-1 counts (country x month) and the seasonally adjusted log outcome."""
    d = pd.read_csv(VISAS, encoding="utf-8-sig")
    counts = (d[d.measure == "f1_issuances"]
              .pivot_table(index="unit_id", columns="period", values="value", aggfunc="sum")
              .fillna(0).drop(index=EXCLUDE, errors="ignore"))
    counts = counts[counts[[c for c in counts.columns if c.startswith("2024")]].sum(axis=1) >= min_2024]
    # log(1 + F-1) minus the country's 2023-24 average for the same calendar month
    y = np.log1p(counts)
    cal = pd.Series([c[5:] for c in y.columns], index=y.columns)
    season_cols = [c for c in y.columns if c[:4] in SEASON_YEARS]
    season = y[season_cols].T.groupby(cal[season_cols]).mean().T
    y = y - season[cal.values].set_axis(y.columns, axis=1)
    for country, month in LIFTED.items():
        if country in y.index:
            y.loc[country, [c for c in y.columns if c >= month]] = np.nan
    return counts, y


def effect(y, banned, controls, base):
    """Each month: countries' mean change from base minus controls' mean change from base."""
    change = y.sub(y[base].mean(axis=1), axis=0)
    return change.loc[banned].mean() - change.loc[controls].mean()


def monthly_effect(y, sample, rng):
    banned_all = {c for b in BANS.values() for c in b["countries"]}
    controls = [c for c in y.index if c not in banned_all]
    rows = []
    for ban, b in BANS.items():
        banned = [c for c in b["countries"] if c in y.index]
        base = base_months(b["signal"])
        est = effect(y, banned, controls, base)
        boots = np.array([effect(y, list(rng.choice(banned, len(banned))),
                                 list(rng.choice(controls, len(controls))), base).values
                          for _ in range(N_BOOT)])
        lo, hi = np.nanpercentile(boots, [2.5, 97.5], axis=0)
        for i, month in enumerate(y.columns):
            rows.append(dict(
                ban=ban, sample=sample, month=month,
                period=("base" if month in base else "signal_to_ban" if b["signal"] <= month < b["event"]
                        else "after_ban" if month >= b["event"] else "before_base"),
                effect_pct=np.expm1(est[month]), ci_low_pct=np.expm1(lo[i]), ci_high_pct=np.expm1(hi[i]),
                n_banned=len(banned), n_controls=len(controls)))
    return rows


def actual_vs_expected(counts):
    """Expected = banned group's usual seasonal pattern x its base-period level x the controls'
    change since the base period (all on group totals)."""
    banned_all = {c for b in BANS.values() for c in b["countries"]}
    controls = [c for c in counts.index if c not in banned_all]
    cal = pd.Series([c[5:] for c in counts.columns], index=counts.columns)
    season_cols = [c for c in counts.columns if c[:4] in SEASON_YEARS]

    def usual(group):
        s = counts.loc[group, season_cols].sum().groupby(cal[season_cols]).mean()
        return pd.Series(s[cal.values].values, index=counts.columns)

    rows = []
    for ban, b in BANS.items():
        banned, base = [c for c in b["countries"] if c in counts.index], base_months(b["signal"])
        act_b, act_c = counts.loc[banned].sum(), counts.loc[controls].sum()
        usual_b, usual_c = usual(banned), usual(controls)
        level = act_b[base].sum() / usual_b[base].sum()
        trend = (act_c / usual_c) / (act_c[base].sum() / usual_c[base].sum())
        expected = usual_b * level * trend
        rows += [dict(ban=ban, month=m, actual=int(act_b[m]), expected=round(expected[m], 1),
                      gap_pct=act_b[m] / expected[m] - 1) for m in counts.columns]
    return rows


def onset(df):
    """First month from the signal on whose 95% interval is below zero in it and the next month."""
    out = {}
    for ban, g in df.groupby("ban"):
        g = g[g.month >= BANS[ban]["signal"]].reset_index(drop=True)
        below = (g.ci_high_pct < 0).tolist()
        hit = next((i for i in range(len(below) - 1) if below[i] and below[i + 1]), None)
        out[ban] = None if hit is None else g.month[hit]
    return out


def main():
    rng = np.random.default_rng(20250609)
    rows = []
    for sample, min_2024 in SAMPLES.items():
        counts, y = load(min_2024)
        rows += monthly_effect(y, sample, rng)
        if sample == "main":
            expected = pd.DataFrame(actual_vs_expected(counts))
    effects = pd.DataFrame(rows)

    OUT.mkdir(parents=True, exist_ok=True)
    effects.to_csv(OUT / "policy_monthly_effect.csv", index=False, float_format="%.4f")
    expected.to_csv(OUT / "policy_actual_vs_expected.csv", index=False, float_format="%.4f")

    for sample, g in effects.groupby("sample"):
        pre = g[(g.period == "before_base") & (g.month >= "2023-01")]
        print(f"{sample}: onset {onset(g)}; months before base (2023 on) with interval excluding 0: "
              + ", ".join(f"{ban} {((p.ci_low_pct > 0) | (p.ci_high_pct < 0)).sum()}/{len(p)}"
                          for ban, p in pre.groupby("ban")))
    print(f"written to {OUT}")


if __name__ == "__main__":
    main()
