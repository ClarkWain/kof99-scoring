from pathlib import Path
import csv
import re
from collections import defaultdict

root = Path(__file__).resolve().parent

def read(name):
    with (root / name).open(encoding="utf-8-sig", newline="") as file:
        return list(csv.reader(file))[1:]

def check(ok, label):
    if not ok:
        raise ValueError(label)

multipliers = {int(row[0]): list(map(int, row[1:])) for row in read("倍率表.csv")}
check(len(multipliers) == 8 and all(len(v) == 5 for v in multipliers.values()), "multiplier table")
samples = defaultdict(list)
for row in read("命中与加分关键帧.csv"):
    samples[row[0]].append(row)
check(len(samples) == len(read("招式实测.csv")) == 18, "case count")
for name, start, end, damage, points, changes in read("招式实测.csv"):
    data = samples[name]
    check(data[0][3] == start and data[-1][3] == end and int(start)-int(end) == int(damage), name)
    check(int(data[-1][4])-int(data[0][4]) == int(points), name)
    observed = " / ".join(b[1]+"→"+b[4] for a, b in zip(data, data[1:]) if b[4] != a[4])
    check((observed or "无") == changes, name)
for file in sorted((root / "TAS").glob("*-events.csv")):
    rating = int(file.stem.split("-")[1])
    data = read(file)
    check((file.parent / file.name.replace("-events.csv", ".lua")).is_file(), file)
    row = next(r for r in data if int(r[9]) == rating)
    check(int(row[8]) + multipliers[8][0] * sum(map(int, row[11:15])) == rating, file)
    check(int(data[-1][10]) == rating, file)
    print(file.name, rating)
check(len(list((root / "TAS").glob("*-events.csv"))) == 4, "TAS count")
check(129 + multipliers[4][0] * (17+18+5) == 209, "normal game")
for team, score, frame, address, result in read("乱入边界.csv"):
    expected = "进结局" if int(team) >= 7 or int(score)<200 else "八神" if int(score)<280 else "真京"
    check(result.startswith(expected), (team,score))
# The 1P BUG test uses controlled conditions and stays separate from TAS.
def bug_frames(name):
    with (root / "K9999" / name).open(encoding="utf-8-sig", newline="") as f:
        return {int(r["t"]): r for r in csv.DictReader(f)}

for name, press, base, result in [("run.csv", 112, 9999990, 9999), ("late.csv", 123, 128, 208)]:
    log = bug_frames(name)
    check(int(log[press]["key1"]) & 16 and log[1]["base"] == "108", name)
    if name == "run.csv":
        check(log[256]["base"] == "108" and log[257]["pending"] == "297C0001", name)
        check(log[257]["base"] == "9999990" and log[735]["output"] == "9990", name)
    row = log[950]
    bonus = sum(int(row[k]) for k in ("lifeBonus", "timeBonus", "perfect", "sweep")) * multipliers[4][0]
    check(bonus == 80 and int(row["base"]) == base, name)
    check(min(9999, base % 10000 + bonus) == result == int(row["output"]) == int(log[1550]["rating"]), name)
    print(name, result)
for doc in root.rglob("*.md"):
    for link in re.findall(r"\]\(([^)]+)\)", doc.read_text(encoding="utf-8-sig")):
        if "://" not in link:
            check((doc.parent/link).is_file(), link)
print("Checked 18 cases, 4 TAS results, bonus and encounter data, and local links.")
