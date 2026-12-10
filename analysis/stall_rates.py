"""Recompute the stall rates and 95% Wilson intervals behind the study.

Usage: python analysis/stall_rates.py
Reads the CSV exports in data/ and prints one table per breakdown.
"""
import csv
import math
from pathlib import Path

DATA = Path(__file__).resolve().parent.parent / "data"
Z = 1.96


def wilson(k, n, z=Z):
    """95% Wilson score interval for k successes out of n."""
    p = k / n
    den = 1 + z * z / n
    centre = (p + z * z / (2 * n)) / den
    half = z * math.sqrt(p * (1 - p) / n + z * z / (4 * n * n)) / den
    return centre - half, centre + half


def report(filename, key, skip=()):
    print(f"\n== {filename} ==")
    print(f"{key:<18}{'at shipping':>12}{'stall %':>9}{'95% CI':>16}")
    with open(DATA / filename, newline="") as f:
        for row in csv.DictReader(f):
            if row[key] in skip:
                continue
            n = int(row["added_shipping"])
            k = int(row["added_payment"])
            lo, hi = wilson(k, n)
            stall = 100 * (1 - k / n)
            print(f"{row[key]:<18}{n:>12,}{stall:>9.1f}   {100*(1-hi):5.1f} - {100*(1-lo):5.1f}")


def overall():
    with open(DATA / "q1_events.csv", newline="") as f:
        users = {r["event_name"]: int(r["users"]) for r in csv.DictReader(f)}
    ship, pay = users["add_shipping_info"], users["add_payment_info"]
    print(f"Overall: {ship:,} users at shipping, {pay:,} reached payment, "
          f"stall rate {100 * (1 - pay / ship):.1f}%")


if __name__ == "__main__":
    overall()
    report("q5_device.csv", "device")
    report("q6_week.csv", "week_start", skip={"2020-10-26"})  # partial week (1 Nov only)
    report("q7_country.csv", "country")
    report("q8_medium.csv", "medium")
