"""Figures from the outputs of policy_model.py.

Usage:
    python policy_figures.py
"""

from pathlib import Path

import matplotlib
import matplotlib.pyplot as plt
import matplotlib.ticker as mtick
import pandas as pd

matplotlib.use("Agg")

ROOT = Path(__file__).resolve().parents[2]
DATA = ROOT / "data" / "policy_effect"
FIG = ROOT / "proposal" / "figures"

# Reference palette (dataviz skill): categorical slots 1-2, chrome and ink.
BLUE, ORANGE = "#257de0", "#f47230"
INK, INK2, GRID, AXIS, SHADE = "#191919", "#666666", "#e7e7e7", "#c2c2c2", "#f2f2f2"

BANS = {
    "jun2025": dict(title="June 2025 ban", signal="2025-01", event="2025-06", signal_name="EO 14161"),
    "jan2026": dict(title="January 2026 ban", signal="2025-06", event="2026-01", signal_name="State cable"),
}

plt.rcParams.update({
    "font.family": ["Segoe UI", "DejaVu Sans"], "font.size": 10, "text.color": INK,
    "axes.edgecolor": AXIS, "axes.labelcolor": INK2, "axes.titlesize": 11, "axes.titleweight": "bold",
    "axes.titlelocation": "left", "axes.spines.top": False, "axes.spines.right": False,
    "axes.grid": True, "axes.axisbelow": True, "grid.color": GRID, "grid.linewidth": 0.8,
    "xtick.color": INK2, "ytick.color": INK2, "legend.frameon": False, "figure.dpi": 150,
})


def ts(month):
    return pd.Period(month, "M").to_timestamp()


def mark_ban(ax, ban, text_y):
    """Shade signal-to-ban and draw the signal and ban lines."""
    b = BANS[ban]
    ax.axvspan(ts(b["signal"]), ts(b["event"]), color=SHADE, zorder=0)
    for month, name in ((b["signal"], b["signal_name"]), (b["event"], "Ban effective")):
        ax.axvline(ts(month), color=INK2, lw=1, ls=(0, (3, 3)), zorder=1)
        ax.text(ts(month), text_y, f" {name}", color=INK2, fontsize=8.5, va="top", ha="left")


def figure1():
    k = pd.read_csv(DATA / "policy_actual_vs_expected.csv")
    fig, axes = plt.subplots(2, 1, figsize=(9, 6.6))
    for ax, (ban, b) in zip(axes, BANS.items()):
        d = k[(k.ban == ban) & (k.month >= "2023-01")]
        x = [ts(m) for m in d.month]
        top = max(d.actual.max(), d.expected.max()) * 1.18
        mark_ban(ax, ban, top * 0.98)
        ax.plot(x, d.expected, color=ORANGE, lw=2, ls=(0, (4, 2)), label="Expected without the ban")
        ax.plot(x, d.actual, color=BLUE, lw=2, label="Actual")
        ax.annotate("Expected", (x[-1], d.expected.iloc[-1]), xytext=(6, 4), textcoords="offset points",
                    fontsize=9)
        ax.annotate("Actual", (x[-1], d.actual.iloc[-1]), xytext=(6, -2), textcoords="offset points",
                    fontsize=9)
        ax.set_ylim(0, top)
        ax.yaxis.set_major_formatter(mtick.StrMethodFormatter("{x:,.0f}"))
        ax.set_title(b["title"])
        ax.set_ylabel("F-1 visas issued")
    axes[0].legend(loc="upper left", ncol=2, fontsize=9)
    fig.suptitle("Figure 1. Actual vs. expected F-1 visas, banned countries combined", x=0.01, ha="left",
                 fontsize=12.5, fontweight="bold")
    fig.tight_layout()
    fig.savefig(FIG / "policy_fig1_actual_vs_expected.png", bbox_inches="tight")


def figure2():
    e = pd.read_csv(DATA / "policy_monthly_effect.csv")
    samples = [("main", "All countries (≥12 F-1 visas in 2024)", BLUE, "-"),
               ("large_senders", "Larger senders only (≥60 in 2024)", ORANGE, (0, (4, 2)))]
    fig, axes = plt.subplots(1, 2, figsize=(10, 3.8), sharey=True)
    for ax, (ban, b) in zip(axes, BANS.items()):
        mark_ban(ax, ban, 0.3)
        ax.axhline(0, color=AXIS, lw=1)
        for sample, label, color, ls in samples:
            d = e[(e.ban == ban) & (e["sample"] == sample) & (e.month >= "2024-01")]
            ax.plot([ts(m) for m in d.month], d.effect_pct, color=color, lw=2, ls=ls, label=label)
        ax.set_title(b["title"])
        ax.set_ylim(-1.05, 0.35)
        ax.yaxis.set_major_formatter(mtick.PercentFormatter(1.0, decimals=0))
        ax.tick_params(axis="x", labelrotation=30)
    axes[0].set_ylabel("F-1 issuances vs. controls")
    fig.suptitle("Figure 2. Effect by month, two samples", x=0.01, ha="left", fontsize=12.5,
                 fontweight="bold")
    fig.tight_layout()
    handles, labels = axes[0].get_legend_handles_labels()
    fig.legend(handles, labels, loc="upper center", bbox_to_anchor=(0.5, 0.0), ncol=2, fontsize=9)
    fig.savefig(FIG / "policy_fig2_robustness.png", bbox_inches="tight")


def main():
    FIG.mkdir(parents=True, exist_ok=True)
    figure1()
    figure2()
    print(f"figures written to {FIG}")


if __name__ == "__main__":
    main()
