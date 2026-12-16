"""The Learned Play Style's network (GDD 14aa, M46 step 2).

Step 3 plays this network in Swift, so it keeps to what gives the same answer on every computer
(ADR 0013): Linear layers, ReLU, embeddings (table lookups), max and mean pooling, gathers, and
3x3 convolutions over the Backpack grid. No attention, softmax, normalization or any other `exp`,
`pow` or `sqrt`. Sampling happens only in Python while training; play takes the argmax.

Every part of the observation becomes a vector: the Run, each enemy, offer, owned Item,
Encounter option and offered Boon, and each Backpack cell. A few rounds of exchange follow:
- the Run vector reads the pooled Items, enemies and cells;
- the cells, laid out as the 6 by 7 grid, read their neighbors through convolutions, so
  adjacency (which drives synergies, Lines, Clusters and Recipes) is seen directly;
- each owned Item reads the cells it covers, and each cell reads the Item covering it;
- every other vector reads the Run vector.
Then each pick's logit comes from the vector it is about (an offer's, an owned Item's...) or from
the Run vector for Fight, reroll and the other plain choices. A target's logit for a cell and
rotation comes from that cell's vector, asked by the picked vector; Storage and sell come from
the picked vector alone. The value comes from the Run vector.
"""
from __future__ import annotations

import math

import torch
import torch.nn as nn
import torch.nn.functional as F

from .env import Spec

GLOBAL_CATEGORICAL = ["region", "path", "cultivator", "encounter", "boonOffer0", "boonOffer1", "boonOffer2"]
OPTION_FIELDS = 12  # per Encounter option in the global part: 9 kinds, health cost, lethal, stake


def raw_observations(states: list[dict]) -> tuple[torch.Tensor, torch.Tensor, torch.Tensor, torch.Tensor]:
    """The global, token, enemy and grid parts of `reset` and `step` answers, as float32."""
    return tuple(torch.tensor([s["obs"][part] for s in states], dtype=torch.float32)
                 for part in ("global", "tokens", "enemies", "grid"))


class Batcher:
    """Turns `reset` and `step` answers into tensors, splitting categorical fields out."""

    def __init__(self, spec: Spec, device: torch.device):
        self.spec = spec
        self.device = device
        g = spec.fields["global"]
        self.g_cat = [g.index(n) for n in GLOBAL_CATEGORICAL]
        option_start = g.index("option0_takeItem")
        self.g_options = list(range(option_start, option_start + OPTION_FIELDS * spec.slots["encounter"]))
        skip = set(self.g_cat) | set(self.g_options)
        self.g_num = [i for i in range(len(g)) if i not in skip]
        t = spec.fields["token"]
        self.t_item = t.index("item")
        self.t_num = [i for i in range(len(t)) if i != self.t_item]
        e = spec.fields["enemy"]
        self.e_enemy, self.e_rival = e.index("enemy"), e.index("rival")
        self.e_num = [i for i in range(len(e)) if i not in (self.e_enemy, self.e_rival)]
        gr = spec.fields["grid"]
        self.c_slot = gr.index("ownedSlot")
        self.c_num = [i for i in range(len(gr)) if i != self.c_slot]
        self.grid_width = len(gr)

    def __call__(self, states: list[dict]) -> dict[str, torch.Tensor]:
        return self.split(*raw_observations(states))

    def split(self, g: torch.Tensor, tok: torch.Tensor, en: torch.Tensor, grid: torch.Tensor) -> dict[str, torch.Tensor]:
        """The network's inputs from the four raw parts, in any float type, on any device."""
        d, n = self.device, g.shape[0]
        g, tok, en = g.to(d, torch.float32), tok.to(d, torch.float32), en.to(d, torch.float32)
        grid = grid.to(d, torch.float32).view(n, -1, self.grid_width)
        return {
            "g_num": g[:, self.g_num].to(d),
            "g_cat": g[:, self.g_cat].long().to(d),
            "options": g[:, self.g_options].view(n, -1, OPTION_FIELDS).to(d),
            "tok_num": tok[:, :, self.t_num].to(d),
            "tok_item": tok[:, :, self.t_item].long().to(d),
            "en_num": en[:, :, self.e_num].to(d),
            "en_enemy": en[:, :, self.e_enemy].long().to(d),
            "en_rival": en[:, :, self.e_rival].long().to(d),
            "cell_num": grid[:, :, self.c_num].to(d),
            "cell_slot": grid[:, :, self.c_slot].long().to(d),
        }


def mlp(inputs: int, width: int) -> nn.Sequential:
    return nn.Sequential(nn.Linear(inputs, width), nn.ReLU(), nn.Linear(width, width))


def pooled(x: torch.Tensor, present: torch.Tensor) -> torch.Tensor:
    """Max and mean over the present rows, zeros when none is present."""
    p = present.unsqueeze(-1)
    count = p.sum(1).clamp(min=1)
    mean = (x * p).sum(1) / count
    big = torch.where(p > 0, x, torch.full_like(x, -1e9)).amax(1)
    big = torch.where(p.sum(1) > 0, big, torch.zeros_like(big))
    return torch.cat([big, mean], -1)


class Exchange(nn.Module):
    """One round of every vector reading the others (see the module docstring)."""

    def __init__(self, width: int, rows: int, columns: int):
        super().__init__()
        self.rows, self.columns = rows, columns
        self.run = mlp(width * 7, width)
        self.conv1 = nn.Conv2d(width, width, 3, padding=1)
        self.conv2 = nn.Conv2d(width, width, 3, padding=1)
        self.cell_run = nn.Linear(width, width)
        self.cell_cover = nn.Linear(width, width)
        self.owned = mlp(width * 3, width)
        self.other = mlp(width * 2, width)

    def forward(self, run, enemies, offers, owned, options, boons, cells, present, slot):
        w = run.shape[-1]
        n = run.shape[0]
        items = torch.cat([offers, owned, options], 1)
        ctx = torch.cat([run, pooled(items, present["items"]), pooled(enemies, present["enemies"]),
                         cells.mean(1), cells.amax(1)], -1)
        run = run + self.run(ctx)
        # Cells as a grid, row by row.
        grid = cells.transpose(1, 2).reshape(n, w, self.rows, self.columns)
        grid = grid + self.conv2(F.relu(self.conv1(F.relu(grid))))
        cells = grid.reshape(n, w, -1).transpose(1, 2) + self.cell_run(run).unsqueeze(1)
        # Owned Items read the cells they cover (slot 0 means no Item).
        sums = torch.zeros(n, owned.shape[1] + 1, w, device=run.device).scatter_add(
            1, slot.unsqueeze(-1).expand(-1, -1, w), cells)
        counts = torch.zeros(n, owned.shape[1] + 1, device=run.device).scatter_add(
            1, slot, torch.ones_like(slot, dtype=cells.dtype))
        under = (sums / counts.clamp(min=1).unsqueeze(-1))[:, 1:]
        r = run.unsqueeze(1)
        owned = owned + self.owned(torch.cat([owned, under, r.expand_as(owned)], -1))
        # Cells read the Item covering them.
        cover = torch.gather(F.pad(owned, (0, 0, 1, 0)), 1, slot.unsqueeze(-1).expand(-1, -1, w))
        cells = cells + self.cell_cover(cover)
        offers = offers + self.other(torch.cat([offers, r.expand_as(offers)], -1))
        options = options + self.other(torch.cat([options, r.expand_as(options)], -1))
        enemies = enemies + self.other(torch.cat([enemies, r.expand_as(enemies)], -1))
        boons = boons + self.other(torch.cat([boons, r.expand_as(boons)], -1))
        return run, enemies, offers, owned, options, boons, cells


class Policy(nn.Module):
    def __init__(self, spec: Spec, width: int = 128, rounds: int = 3):
        super().__init__()
        self.spec = spec
        s, v, f = spec.slots, spec.vocab, spec.fields
        self.n_offer, self.n_owned, self.n_enc, self.n_boon = s["offer"], s["owned"], s["encounter"], s["boon"]
        self.n_enemy, self.n_cell = s["enemy"], spec.cells
        self.rows, self.columns = spec.raw["rows"], spec.raw["columns"]
        self.width = width
        n_g_num = len(f["global"]) - len(GLOBAL_CATEGORICAL) - OPTION_FIELDS * self.n_enc
        n_t_num = len(f["token"]) - 1
        n_e_num = len(f["enemy"]) - 2
        n_c_num = len(f["grid"]) - 1
        self.t_present = 0  # "present" is the first token field, and the first enemy field
        assert f["token"][0] == "present" and f["enemy"][0] == "present"

        def emb(n, dim):
            return nn.Embedding(n + 1, dim)  # index 0 is "none"

        self.item = emb(len(v["item"]), 32)
        self.enemy = emb(len(v["enemy"]), 32)
        self.cultivator = emb(len(v["cultivator"]), 16)
        self.path = emb(len(v["path"]), 8)
        self.region = emb(len(v["region"]), 8)
        self.encounter = emb(len(v["encounter"]), 8)
        self.boon = emb(len(v["boon"]), width)

        self.g_in = mlp(n_g_num + 16 + 8 + 8 + 8, width)
        self.t_in = mlp(n_t_num + 32, width)
        self.o_in = nn.Linear(OPTION_FIELDS, width)  # added onto the Encounter vectors
        self.e_in = mlp(n_e_num + 32 + 16, width)
        self.c_in = nn.Linear(n_c_num, width)
        self.cell_pos = nn.Parameter(torch.randn(self.n_cell, width) * 0.02)
        self.cover_in = nn.Linear(width, width)
        self.exchanges = nn.ModuleList(Exchange(width, self.rows, self.columns) for _ in range(rounds))

        self.offer_logit = nn.Linear(width, 1)
        self.owned_logit = nn.Linear(width, 1)
        self.seal_logit = nn.Linear(width, 1)
        self.plain_logit = nn.Linear(width, 5)  # reroll, buy a cell, Fight, Pass, enter the Encounter
        self.option_logit = nn.Linear(width, 1)
        self.boon_logit = nn.Linear(width, 1)
        self.query = nn.Linear(width, width)
        self.place_key = nn.Linear(width, 4 * width)
        self.other_target = nn.Linear(width, 2)  # Storage Ring, sell
        self.value = nn.Sequential(nn.Linear(width, width), nn.ReLU(), nn.Linear(width, 1))

        p = spec.picks
        assert p["offer"] == 0 and p["owned"] == self.n_offer and p["seal"] == p["owned"] + self.n_owned
        assert p["reroll"] == p["seal"] + self.n_offer and p["fight"] == p["reroll"] + 2
        assert p["encounter"] == p["reroll"] + 5 and p["boon"] == p["encounter"] + self.n_enc
        assert spec.pick_count == p["boon"] + self.n_boon
        assert spec.target_count == self.n_cell * 4 + 2

    def encode(self, b: dict[str, torch.Tensor]):
        """The vectors after the exchanges: Run, enemies, offers, owned, Encounter, Boons, cells."""
        gc = b["g_cat"]  # region, path, cultivator, encounter, boon offers
        run = self.g_in(torch.cat([b["g_num"], self.cultivator(gc[:, 2]), self.path(gc[:, 1]),
                                   self.region(gc[:, 0]), self.encounter(gc[:, 3])], -1))
        enemies = self.e_in(torch.cat([b["en_num"], self.enemy(b["en_enemy"]), self.cultivator(b["en_rival"])], -1))
        items = self.t_in(torch.cat([b["tok_num"], self.item(b["tok_item"])], -1))
        no, nw = self.n_offer, self.n_owned
        offers, owned = items[:, :no], items[:, no:no + nw]
        options = items[:, no + nw:] + self.o_in(b["options"])
        boons = self.boon(gc[:, 4:7])
        slot = b["cell_slot"]
        cover = torch.gather(F.pad(owned, (0, 0, 1, 0)), 1, slot.unsqueeze(-1).expand(-1, -1, self.width))
        cells = self.c_in(b["cell_num"]) + self.cell_pos + self.cover_in(cover)
        present = {"items": b["tok_num"][:, :, self.t_present], "enemies": b["en_num"][:, :, 0]}
        x = (run, enemies, offers, owned, options, boons, cells)
        for exchange in self.exchanges:
            x = exchange(*x, present, slot)
        return x

    def pick_logits(self, x) -> torch.Tensor:
        run, _, offers, owned, options, boons, _ = x
        return torch.cat([self.offer_logit(offers).squeeze(-1), self.owned_logit(owned).squeeze(-1),
                          self.seal_logit(offers).squeeze(-1), self.plain_logit(run),
                          self.option_logit(options).squeeze(-1), self.boon_logit(boons).squeeze(-1)], -1)

    def target_logits(self, x, picks: torch.Tensor) -> torch.Tensor:
        """Target logits given each row's pick: cells x rotations (cell-major), Storage, sell."""
        run, _, offers, owned, _, _, cells = x
        n = run.shape[0]
        # The vector a pick is about: an offer's, an owned Item's, else the Run's (buying a cell).
        about = torch.cat([offers, owned, run.unsqueeze(1).expand(-1, self.spec.pick_count - self.n_offer - self.n_owned, -1)], 1)
        picked = about[torch.arange(n, device=run.device), picks]
        q = self.query(picked)
        keys = self.place_key(cells).view(n, self.n_cell, 4, self.width)
        place = torch.einsum("bcrd,bd->bcr", keys, q).reshape(n, -1) / math.sqrt(self.width)
        return torch.cat([place, self.other_target(picked)], -1)

    def values(self, x) -> torch.Tensor:
        return self.value(x[0]).squeeze(-1)


def masked(logits: torch.Tensor, mask: torch.Tensor) -> torch.Tensor:
    return logits.masked_fill(~mask, -1e9)
