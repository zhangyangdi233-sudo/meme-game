"""Fits `ElevatorCar.GRADED`, `GRADE_IN` and `GRADE_OUT` to what `measure_elevator_grade.gd` wrote.

The car's colours have to come out of the basement's grading (AgX, exposure, contrast, saturation) as they come out of
the opening's. AgX mixes the channels, so a curve alone turns the gold pink: the colours are turned, put through the
curve and turned back. Greys pass both turns unchanged.

Run: python tools/fit_elevator_grade.py <folder>      (needs numpy)
"""
import sys

import numpy as np

STEPS, TOP, KNOTS, REACH, CURVE_TOP = 40, 8.0, 17, 1.2, 6.0
# The car's surfaces (ElevatorCar.SURFACES), its notices and its lights.
COLOURS = np.array([
    [.58, .455, .175], [.60, .42, .13], [.30, .145, .055], [.40, .425, .46], [.34, .33, .315], [.70, .66, .55], [1, 1, 1],
    [1, .95, .75], [.8, .2, .1], [.1, .12, .2], [.25, .4, .45], [.8, .7, .2], [.82, .95, .2], [.17, .135, .105],
])


def table(name):
    data = np.fromfile(f"{sys.argv[1]}/{name}.bin", dtype=np.float32).reshape(-1, 4)
    return data[:STEPS ** 3, :3].astype(np.float64).reshape(STEPS, STEPS, STEPS, 3)  # [blue][green][red]


def look(graded, colours):
    """What a level shows for these colours, for the eye (sRGB), read between the measured ones."""
    at = np.cbrt(np.clip(colours, 0, TOP) / TOP) * (STEPS - 1)
    low = np.minimum(at.astype(int), STEPS - 2)
    part = at - low
    out = 0
    for corner in range(8):
        step = np.array([corner & 1, corner >> 1 & 1, corner >> 2])
        weight = np.where(step == 1, part, 1 - part).prod(axis=1)
        r, g, b = (low + step).T
        out = out + weight[:, None] * graded[b, g, r]
    return np.where(out <= 0.0031308, out * 12.92, 1.055 * np.clip(out, 1e-9, None) ** (1 / 2.4) - 0.055)


def turn(p):
    """A matrix (by rows) whose rows add up to 1."""
    return np.eye(3) + np.array([[-p[0] - p[1], p[0], p[1]], [p[2], -p[2] - p[3], p[3]], [p[4], p[5], -p[4] - p[5]]])


def fit(wrong, start, ridge):
    """Least squares by Levenberg-Marquardt, held near `start`."""
    p, damping = start.copy(), 1e-2
    full = lambda q: np.r_[wrong(q), ridge * (q - start)]
    error = full(p)
    for _ in range(100):
        slope = np.stack([(full(p + step) - error) / 1e-4 for step in np.eye(len(p)) * 1e-4], axis=1)
        tried = p + np.linalg.solve(slope.T @ slope + damping * np.eye(len(p)), -slope.T @ error)
        after = full(tried)
        if after @ after < error @ error:
            p, error, damping = tried, after, damping * 0.5
        else:
            damping *= 3
    return p


opening, basement = table("opening"), table("basement")
knots = np.linspace(0, REACH, KNOTS)
# The curve: the grey that looks in the basement as each knot's grey does in the opening.
low, high = np.zeros(KNOTS), np.full(KNOTS, CURVE_TOP)
wanted = look(opening, np.repeat(knots[:, None], 3, axis=1))[:, 1]
for _ in range(30):
    middle = (low + high) / 2
    darker = look(basement, np.repeat(middle[:, None], 3, axis=1))[:, 1] < wanted
    low, high = np.where(darker, middle, low), np.where(darker, high, middle)
curve = (low + high) / 2

colours = np.clip(np.concatenate([COLOURS * level for level in np.linspace(0.03, 1, 40)]), 0, 1.1)
target = look(opening, colours)
regrade = lambda p: np.clip(np.interp(np.clip(colours @ turn(p[:6]).T, 0, REACH), knots, curve) @ turn(p[6:]).T, 0, TOP)
best = fit(lambda p: (look(basement, regrade(p)) - target).ravel(), np.zeros(12), 0.5)
left = np.abs(look(basement, regrade(best)) - target).reshape(-1, len(COLOURS), 3)
print("GRADED", curve.round(3).tolist())
for name, p in (("GRADE_IN", best[:6]), ("GRADE_OUT", best[6:])):
    print(name, "Basis(" + ", ".join("Vector3(%s)" % ", ".join("%.4f" % v for v in column) for column in turn(p).T) + ")")
print("left over: mean %.3f, worst %.3f; by colour" % (left.mean(), left.max()), left.max(axis=(0, 2)).round(3).tolist())
