"""Plot summary data. Optionally render signal centerlines from two private DEF files."""
import argparse
import re
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.collections import LineCollection

from review import ROOT, grouped, load, pair, savings

OUT = ROOT / "docs" / "figures"
NAVY, BLUE, TEAL, RED = "#10243b", "#3265ac", "#008073", "#bd483a"
plt.rcParams.update({"font.family": "DejaVu Sans", "text.color": NAVY,
                     "axes.labelcolor": NAVY, "xtick.color": NAVY, "ytick.color": NAVY,
                     "axes.spines.top": False, "axes.spines.right": False,
                     "axes.spines.left": False, "axes.edgecolor": "#ccd7df",
                     "font.size": 11})


def save(fig, name):
    fig.savefig(OUT / (name + ".png"), dpi=165, facecolor=fig.get_facecolor())
    plt.close(fig)


def comparisons():
    fig, axs = plt.subplots(1, 2, figsize=(12, 4.4))
    fig.subplots_adjust(left=.073, right=.97, bottom=.18, top=.73, wspace=.29)
    fig.text(.035, .88, "Mapped cell area vs. setup slack", weight="bold", size=18)
    fig.text(.035, .80, "Genus  /  slow corner     •     Labels show target period     •     Shading starts at +100 ps", size=11)
    for ax, (name, data) in zip(axs, grouped(load("counter_genus"), "design").items()):
        ax.set_title(name, loc="left", size=13, weight="bold")
        ax.axvspan(100, 475, color="#e3f3ef")
        ax.axvline(100, ls="--", color=TEAL, lw=1.0, alpha=.55)
        ax.set_xlim(-30, 475)
        ax.grid(axis="y", color="#b7c7d4", alpha=.5)
        ax.set_xlabel("Worst slack (ps)")
        ax.set_ylabel("Cell area (µm²)")
        ax.set_ylim((898, 956) if name == "counter32" else (813, 905))
        for r in data:
            x, y = float(r["wns_ps"]), float(r["area_um2"])
            chosen = r["setting"] == "g_relaxed"
            ax.scatter(x, y, s=135 if chosen else 78, marker="D" if chosen else "o",
                       color=TEAL if chosen else BLUE, edgecolor="white", zorder=3)
            ax.annotate(f"{float(r['clock_period_ps'])/1000:.2f} ns", (x, y),
                        xytext=(0 if x > 100 else 6, 12), textcoords="offset points",
                        ha="center" if x > 100 else "left", weight="bold" if chosen else "normal")
    save(fig, "synthesis")

    fig, axs = plt.subplots(1, 2, figsize=(12, 4.5), sharey=True)
    fig.subplots_adjust(left=.075, right=.97, bottom=.16, top=.69, wspace=.10)
    fig.text(.035, .88, "Where did the wirelength change?", weight="bold", size=18)
    fig.text(.035, .79, "Innovus  /  A_shape minus A_baseline     •     Negative bars mean less wire on that metal layer")
    for ax, (name, rows) in zip(axs, grouped(load("counter_layers"), "design").items()):
        a, b = pair(rows)
        delta = [float(b[f"M{k}_um"]) - float(a[f"M{k}_um"]) for k in range(1, 12)]
        ax.bar(range(11), delta, color=[TEAL if v < 0 else "#cc6b34" for v in delta], width=.72)
        ax.set_axisbelow(True)
        ax.grid(axis="y", color="#dee6ec")
        ax.axhline(0, color=NAVY, lw=1)
        ax.set_xticks(range(11), [f"M{k}" for k in range(1, 12)], fontsize=10)
        ax.set_ylim(-330, 220)
        ax.set_title(name, loc="left", weight="bold", size=13)
        pct = savings(*pair(grouped(load("counter_route"), "design")[name]))
        ax.set_title(f"{pct:.2f}% less wire", loc="right", color=TEAL, weight="bold", size=12)
        for j, v in enumerate(delta):
            if abs(v) >= 100:
                ax.text(j, v + (14 if v > 0 else -14), f"{v:+.0f}", ha="center",
                        va="bottom" if v > 0 else "top", size=10)
    axs[0].set_ylabel("Change in wirelength (µm)")
    save(fig, "layers")


def tracks(path):
    text = path.read_text(errors="replace")
    scale = int(re.search(r"UNITS DISTANCE MICRONS (\d+)", text)[1])
    bounds = re.search(r"DIEAREA \( 0 0 \) \( (\d+) (\d+) \)", text)
    width, height = [int(n) / scale for n in bounds.groups()]
    nets = text.split("\nNETS ")[1].split("END NETS")[0]
    lines = [[], [], []]
    for metal, body in re.findall(r"(?:ROUTED|NEW)\s+M(\d+)([^\n;]+)", nets):
        # DEF RECT coordinates are patch offsets, not routed vertices.
        body = body.split("RECT")[0]
        points = []
        for x, y in re.findall(r"\(\s*([*\d-]+)\s+([*\d-]+)", body):
            points.append(tuple(points[-1][i] if n == "*" else int(n) / scale
                                for i, n in enumerate((x, y))))
        if len(points) > 1:
            if any(x != u and y != v for (x, y), (u, v) in zip(points, points[1:])):
                raise ValueError("Expected Manhattan routing in this DEF")
            lines[min(2, max(0, int(metal)-2))].append(points)
    return width, height, lines


def layout(paths):
    fig = plt.figure(figsize=(12, 5.9), facecolor="#0b192a")
    fig.text(.035, .895, "Signal routing after detail route", color="white", weight="bold", size=19)
    for k, (label, color) in enumerate(zip(("M1–2", "M3", "M4–11"), ("#47e7ce", "#78acff", "#ffb969"))):
        fig.text(.70 + .093*k, .90, label, color=color, weight="bold", size=12)
    for j, (path, name) in enumerate(zip(paths, ("8-bit adder", "64-bit ALU"))):
        w, h, traces = tracks(path)
        ax = fig.add_axes([.035+.485*j, .166, .442, .665], facecolor="#0f2238")
        for segs, color, lw in zip(traces, ("#47e7ce", "#78acff", "#ffb969"), (.95, .92, 1.15)):
            ax.add_collection(LineCollection(segs, colors=color, linewidths=lw if not j else lw*.32,
                                             alpha=.86 if not j else .7))
        ax.set(xlim=(0, w), ylim=(0, h), aspect="equal", xticks=[], yticks=[])
        for edge in ax.spines.values():
            edge.set_visible(True)
            edge.set_color("#395470")
        center = .256+.485*j
        fig.text(center, .090, name, color="white", ha="center", weight="bold", size=14)
        fig.text(center, .038, f"{w:g} × {h:g} µm   /   {('A_shape', 'A_relaxed')[j]}", color="#aac6df",
                 ha="center", size=11)
    save(fig, "routing")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--def-files", type=Path, nargs=2, metavar=("ADDER", "ALU"))
    args = parser.parse_args()
    OUT.mkdir(exist_ok=True, parents=True)
    comparisons()
    if args.def_files:
        layout(args.def_files)
