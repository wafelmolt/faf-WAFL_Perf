#!/usr/bin/env python3
"""Memory trend (32-bit address space) from fa-mem.log files written by fa-mem.sh.

Usage: python3 -I memlog_regression.py LOG [LOG ...] [-o OUTDIR] [--exclude NAME ...]
Each LOG is a fa-mem.log (name = parent folder or file stem). x = minutes since the first sample
(wall clock, not game time); fits ignore the first SKIP minutes (loading). "=== title ===" lines
split a file into separate series. Two fits per series: linear and a + b*ln(x) (saturating).
The matplotlib plot is skipped if matplotlib is missing. Author: Wafèlmolt.
"""
import argparse, os, re, sys
import numpy as np

SKIP, CEILING = 10.0, 3800.0  # minutes ignored; practical 32-bit ceiling in MB
LINE = re.compile(r"^(\d\d):(\d\d):(\d\d)\s+rss=(\d+)Mo\s+adresses32=(\d+)Mo")


def read(path):
    series, title, pts, last, day = [], "", [], None, 0
    for raw in open(path, encoding="utf-8", errors="replace"):
        raw = raw.strip()
        if raw.startswith("==="):
            if len(pts) >= 5:
                series.append((title, list(pts)))
            pts.clear(); title, last, day = raw.strip("= ").strip(), None, 0
            continue
        m = LINE.match(raw)
        if not m:
            continue
        h, mi, s, _rss, ad = (int(v) for v in m.groups())
        t = h * 3600 + mi * 60 + s
        if last is not None and t + day * 86400 < last:
            day += 1  # crossed midnight
        t += day * 86400
        last = t
        pts.append((t, ad))
    if len(pts) >= 5:
        series.append((title, list(pts)))
    out = []
    for title, p in series:
        t0 = p[0][0]
        out.append((title, np.array([(t - t0) / 60 for t, _ in p]), np.array([a for _, a in p], float)))
    return out


def r2(y, pred):
    return 1 - ((y - pred) ** 2).sum() / max(((y - y.mean()) ** 2).sum(), 1e-9)


def fit_linear(x, y, xmin):
    k = x >= xmin
    if k.sum() < 4:
        return None
    a, b = np.polyfit(x[k], y[k], 1)
    return a, b, r2(y[k], a * x[k] + b)


def fit_log(x, y, xmin):
    k = x >= xmin
    if k.sum() < 8:
        return None
    A = np.vstack([np.ones(k.sum()), np.log(x[k])]).T
    c = np.linalg.lstsq(A, y[k], rcond=None)[0]
    return c[0], c[1], r2(y[k], A @ c)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("logs", nargs="+")
    ap.add_argument("-o", default=".")
    ap.add_argument("--exclude", nargs="*", default=[], help="names (parent folder or stem) to skip")
    a = ap.parse_args()
    os.makedirs(a.o, exist_ok=True)
    rows, plots = [], []
    for path in a.logs:
        name = os.path.basename(os.path.dirname(os.path.abspath(path))) if os.path.basename(path) == "fa-mem.log" else os.path.splitext(os.path.basename(path))[0]
        if name in a.exclude:
            continue
        for title, x, y in read(path):
            lin, lg = fit_linear(x, y, SKIP), fit_log(x, y, SKIP)
            if not lin:
                continue
            tail = fit_linear(x, y, max(x.max() - 10, SKIP))
            at = lambda m: ("%.0f" % (lg[0] + lg[1] * np.log(m))) if lg else "-"
            rows.append((name + (" [" + title + "]" if title else ""), x.max(), y.max(), lin, tail, lg, at(45), at(90), at(120)))
            plots.append((name, x, y, lin, lg))
    L = ["| Series | Minutes | Max (MB) | Slope (MB/min) | R² lin | Last-10-min slope | R² ln | ln fit @45 | @90 | @120 |", "|---|---|---|---|---|---|---|---|---|---|"]
    for n, d, mx, lin, tail, lg, a45, a90, a120 in rows:
        L.append("| %s | %.0f | %.0f | %.1f | %.2f | %s | %s | %s | %s | %s |" % (n, d, mx, lin[0], lin[2], "%.1f" % tail[0] if tail else "-", "%.2f" % lg[2] if lg else "-", a45, a90, a120))
    text = "\n".join(L) + "\n"
    open(os.path.join(a.o, "memory_regression.md"), "w", encoding="utf-8").write(text)
    print(text)
    try:
        import matplotlib
        matplotlib.use("Agg")
        import matplotlib.pyplot as plt
    except ImportError:
        print("matplotlib missing: plot skipped", file=sys.stderr)
        return
    fig, ax = plt.subplots(figsize=(11, 6.5))
    for name, x, y, lin, lg in plots:
        ax.plot(x, y, alpha=0.5, lw=1, label=name)
        if lg:
            xs = np.linspace(SKIP, x.max(), 60)
            ax.plot(xs, lg[0] + lg[1] * np.log(xs), ls="--", lw=1.2, color="k", alpha=0.3)
    ax.axhline(CEILING, color="k", ls=":", lw=1)
    ax.set_xlabel("minutes since first sample (wall clock)"); ax.set_ylabel("32-bit address space (MB)")
    ax.grid(alpha=0.3); ax.legend(fontsize=7)
    fig.tight_layout(); fig.savefig(os.path.join(a.o, "memory_trend.png"), dpi=140)


if __name__ == "__main__":
    main()
