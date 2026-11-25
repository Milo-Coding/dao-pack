#!/usr/bin/env python3
"""One-time pass that spreads Item cooldowns apart (GDD 14p, M19).

Many Items share a round cooldown (2.0, 3.0), so they fire on the same tick. This moves each
cooldown Item's cooldown up or down by a step chosen from its id (so it is stable, not random),
then makes sure every Recipe result is still at least as fast as its slowest ingredient was
before, if it was. The result is written back into Content/items.json, where it stays visible
and tunable. Run once; running again on spread values moves them again.

Step size: 0.1 to 0.3 s (multiples of the 0.1 s battle tick), but at most about 8% of the
cooldown, so a 0.8 s dagger moves by 0.1 s and a 4.0 s broadsword by up to 0.3 s.
"""
import hashlib
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ITEMS = ROOT / "Content" / "items.json"
RECIPES = ROOT / "Content" / "recipes.json"


def step_for(item_id: str, cooldown: float) -> float:
    digest = hashlib.sha256(item_id.encode()).digest()
    cap = max(1, min(3, round(cooldown * 0.08 * 10)))  # in tenths of a second
    tenths = 1 + digest[0] % cap
    sign = 1 if digest[1] % 2 else -1
    return sign * tenths / 10


def main() -> int:
    text = ITEMS.read_text()
    items = json.loads(text)
    before = {i["id"]: i["cooldown"] for i in items if i.get("cooldown")}
    after = {}
    for item_id, cd in before.items():
        new = round(cd + step_for(item_id, cd), 1)
        after[item_id] = max(0.5, new)

    # A Recipe result must not lose its edge: if it was at least as fast as an ingredient,
    # it stays so. Repeat until stable, since Recipes chain.
    recipes = json.loads(RECIPES.read_text())
    changed = True
    while changed:
        changed = False
        for r in recipes:
            res = r["result"]
            if res not in after:
                continue
            for ing in r["ingredients"]:
                if ing in after and before[res] <= before[ing] and after[res] > after[ing]:
                    after[res] = after[ing]
                    changed = True

    # Rewrite only the cooldown numbers, keeping the hand formatting of the file.
    out, pos, current = [], 0, None
    pattern = re.compile(r'\{"id": "([a-z0-9_]+)"|"cooldown": ([0-9.]+)')
    for m in pattern.finditer(text):
        if m.group(1):
            current = m.group(1)
            continue
        out.append(text[pos:m.start(2)])
        out.append(f"{after[current]:.1f}")
        pos = m.end(2)
    out.append(text[pos:])
    ITEMS.write_text("".join(out))

    moved = sum(1 for k in before if before[k] != after[k])
    shared = {}
    for v in after.values():
        shared[v] = shared.get(v, 0) + 1
    print(f"moved {moved} of {len(before)} cooldowns; most Items on one value: "
          f"{max(shared.values())} (was {max(list(before.values()).count(v) for v in before.values())})")
    return 0


if __name__ == "__main__":
    sys.exit(main())
