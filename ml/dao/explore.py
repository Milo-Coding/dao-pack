"""The exploration bonus for new build pairs (GDD 14aa, M46 step 4). Training only.

At each Fight, every two Items that touch along a cell edge in the Backpack make a build pair,
named by their two Item ids in either order. Each pair the Run fields earns `scale / sqrt(n)`, where n counts how often that
Sect has fielded it, this time included. Pairs the heuristic Expert's demonstrations field are
counted first, so the bonus pays for builds beyond the Expert's, such as an Echo Scroll among
scrolls that a learner never tried.
"""
from __future__ import annotations

import collections
import math

from .env import Spec


class PairBonus:
    def __init__(self, spec: Spec, scale: float):
        self.scale = scale
        self.fight = spec.picks["fight"]
        self.columns, self.rows = spec.raw["columns"], spec.raw["rows"]
        self.owned_base = spec.slots["offer"]  # owned tokens follow the offers
        self.item_field = spec.field("token", "item")
        g = spec.fields["grid"]
        self.grid_width = len(g)
        self.slot_field = g.index("ownedSlot")
        self.counts: collections.Counter = collections.Counter()

    def pairs(self, state: dict) -> set[tuple[int, int]]:
        """The build pairs in the Backpack of a `reset` or `step` answer, as Item vocab indices."""
        grid, tokens = state["obs"]["grid"], state["obs"]["tokens"]
        w = self.grid_width

        def item(cell: int) -> int:
            slot = int(grid[cell * w + self.slot_field])
            return int(tokens[self.owned_base + slot - 1][self.item_field]) if slot else 0

        def owner(cell: int) -> int:
            return int(grid[cell * w + self.slot_field])

        out = set()
        for r in range(self.rows):
            for c in range(self.columns):
                cell = r * self.columns + c
                a = owner(cell)
                if not a:
                    continue
                for nb in ((cell + 1) if c + 1 < self.columns else None, (cell + self.columns) if r + 1 < self.rows else None):
                    if nb is None:
                        continue
                    b = owner(nb)
                    if b and b != a:
                        x, y = item(cell), item(nb)
                        out.add((min(x, y), max(x, y)))
        return out

    def bonus(self, state: dict, sect: str) -> float:
        """Counts the Fight about to happen from `state` and returns its bonus."""
        if self.scale <= 0:
            return 0.0
        total = 0.0
        for p in self.pairs(state):
            key = (sect, p)
            self.counts[key] += 1
            total += 1 / math.sqrt(self.counts[key])
        return self.scale * total
