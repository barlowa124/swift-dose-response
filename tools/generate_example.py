#!/usr/bin/env python3
"""Generate examples/compound-a.csv: a synthetic 4PL dose-response curve.

True parameters: bottom=8, top=92, ec50=0.5, hill=1.6, with uniform
noise of +/-2 response units from a fixed seed. Doses are log-spaced
from 1e-3 to ~31.6 uM.
"""
import random

BOTTOM, TOP, EC50, HILL = 8.0, 92.0, 0.5, 1.6
rng = random.Random(20261123)

def model(dose):
    return BOTTOM + (TOP - BOTTOM) / (1.0 + (EC50 / dose) ** HILL)

rows = ["dose,response"]
for i in range(16):
    dose = 10 ** (-3.0 + i * 0.3)
    response = model(dose) + rng.uniform(-2.0, 2.0)
    rows.append(f"{dose:.6g},{response:.4f}")

with open("examples/compound-a.csv", "w") as f:
    f.write("\n".join(rows) + "\n")
print("wrote examples/compound-a.csv")
