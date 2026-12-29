"""Render the Icarus testbench VCDs and the complete-group implementation checks."""
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import Polygon
from review import ROOT, counts, load

NAVY, BLUE, GREEN, GOLD = "#10243b", "#3265ac", "#007567", "#aa510b"
OUT = ROOT / "docs/figures"
plt.rcParams.update({"font.family": "DejaVu Sans", "text.color": NAVY, "font.size": 11})


def signals(path: Path):
    """Read scalar and vector changes from the top scope of our 1 ps Icarus traces."""
    names, changes = {}, {}
    scope = time = 0
    text = path.read_text()
    if "1ps" not in text.split("$enddefinitions")[0]:
        raise ValueError("Expected a 1 ps VCD timescale")
    for line in text.splitlines():
        if line.startswith("$scope"):
            scope += 1
        elif line.startswith("$upscope"):
            scope -= 1
        elif scope == 1 and line.startswith("$var"):
            _, _, _, key, name, *_ = line.split()
            names[key] = name
            changes[name] = {}
        elif line.startswith("#"):
            time = int(line[1:]) / 1000
        elif line and line[0] in "01xzbr":
            if line[0] == "r":
                continue
            value, key = line[1:].split() if line[0] == "b" else (line[0], line[1:])
            if key in names:
                changes[names[key]][time] = value
    return changes


def trace(name, title, rows, start, stop, events):
    data = signals(ROOT / "build" / (name + ".vcd"))
    height = len(rows)
    fig, ax = plt.subplots(figsize=(12, 1.56 + height * .48))
    fig.subplots_adjust(left=.12, right=.97, top=1-.95/fig.get_figheight(),
                        bottom=.58/fig.get_figheight())
    fig.text(.025, 1-.35/fig.get_figheight(), title, weight="bold", size=16)
    ax.set(xlim=(start, stop), ylim=(0, height + .8))
    ax.axis("off")
    for t in range(start + 5, stop, 10):
        ax.axvline(t, color="#d5e1eb", lw=.9, ls="--")
        ax.text(t, -.23, str(t), ha="center", size=9)
    ax.text(start-1, -.23, "Time (ns)", ha="right", size=9)
    for t, label in events:
        ax.axvspan(t-1.35, t+1.35, ymax=height/(height+.8), color="#fff0d9")
        ax.text(t, height+.2, label, ha="center", size=10, color=GOLD, weight="bold")
    for idx, (key, fmt) in enumerate(rows):
        y = height-idx-.5
        color = BLUE if key in ("en", "clk", "wr_en", "rd_en", "din") else GREEN
        ax.text(start-1, y, key, va="center", ha="right", family="monospace", weight="bold")
        values = data[key]
        times = [start] + [t for t in values if start < t < stop] + [stop]
        value = values[max(t for t in values if t <= start)]
        for a, b in zip(times, times[1:]):
            value = values.get(a, value)
            n = int(value, 2)
            if fmt is None:
                level = y + (.25 if n else -.25)
                ax.plot([a,b], [level,level], color=color, lw=1.7)
                if a > start:
                    ax.plot([a,a], [y-.25,y+.25], color=color, lw=1.7)
            else:
                ax.add_patch(Polygon([(a,y),(a+.5,y+.32),(b-.5,y+.32),(b,y),
                                      (b-.5,y-.32),(a+.5,y-.32)], edgecolor=color,
                                     facecolor="#f6fafc", lw=1.2))
                ax.text((a+b)/2, y, format(n, fmt), ha="center", va="center", family="monospace")
    fig.savefig(OUT / (name + "_waveform.png"), dpi=160)
    plt.close(fig)


def checks():
    total, *passed = counts(load("innovus"))
    fig, ax = plt.subplots(figsize=(12, 3.4))
    fig.subplots_adjust(left=.18, right=.82, top=.74, bottom=.09)
    fig.text(.025, .85, f"Post-route checks across {total} implementations", weight="bold", size=17)
    ax.axis("off")
    ax.set(xlim=(0,total), ylim=(-.6,3.6))
    labels = ["Setup timing", "Hold timing", "Zero route DRC", "All three"]
    for y, label, n in zip(range(3,-1,-1), labels, passed):
        ax.barh(y, total, height=.59, color="#e6edf3")
        ax.barh(y, n, height=.59, color=GREEN if y == 0 else BLUE)
        ax.text(-12, y, label, va="center", ha="right", weight="bold")
        ax.text(total+12, y, f"{n}   ({n/total:.1%})", va="center", weight="bold")
    fig.savefig(OUT / "implementation_checks.png", dpi=160)
    plt.close(fig)


if __name__ == "__main__":
    trace("counters", "Two counters at the carry boundary  /  hexadecimal",
          [("clk", None), ("en", None), ("binary", "02X"), ("mixed", "02X")],
          120, 210, [(165, "Disabled"), (175, "Carry")])
    trace("fifo", "Synchronous FIFO  /  depth 5, decimal values",
          [("clk", None), ("wr_en", None), ("rd_en", None), ("din", "d"),
           ("count", "d"), ("full", None), ("dout", "d")],
          20, 110, [(65, "Full"), (75, "Write blocked"), (85, "Read only"), (95, "Both")])
    checks()
