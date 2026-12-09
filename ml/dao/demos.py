"""The heuristic Expert's demonstrations (GDD 14aa, M46 step 4).

`Simulator --env` answers `demo` with the Expert's whole Run as the learner sees it: each state
with the pick and target the Expert took. They are kept on the CPU as float16, with each step's
discounted return so the value head can learn from them too, and cached in ml/demos/ by content
hash, observation version, seeds and count, so a second training skips playing them again.
"""
from __future__ import annotations

import random
import time
from pathlib import Path

import torch

from .env import OBSERVATION_VERSION, SimProcess, Spec, mask
from .explore import PairBonus
from .model import raw_observations

CACHE = Path(__file__).resolve().parents[1] / "demos"
DEMO_SEED = 20_000_000  # apart from training (10,000,000 up), selection and evaluation seeds


def plan(spec: Spec, count: int, cultivators: list[str] | None, rng_seed: int = 0) -> list[dict]:
    """`count` demo commands: the Sects in turn, each as a random one of its Cultivators."""
    rng = random.Random(rng_seed)
    by_sect: dict[str, list[str]] = {}
    for c in cultivators or sorted(spec.cultivator_paths):
        by_sect.setdefault(spec.cultivator_paths[c], []).append(c)
    sects = sorted(by_sect)
    return [{"cmd": "demo", "seed": DEMO_SEED + i, "path": sects[i % len(sects)],
             "cultivator": rng.choice(by_sect[sects[i % len(sects)]])} for i in range(count)]


def collect(spec: Spec, count: int, gamma: float, cultivators: list[str] | None = None,
            processes: int = 14, exe: Path | None = None) -> dict:
    """Plays `count` Expert Runs in parallel and returns their steps as tensors."""
    commands = plan(spec, count, cultivators)
    key = f"{spec.content_hash}-v{OBSERVATION_VERSION}-{DEMO_SEED}-{count}-{len(cultivators or spec.cultivator_paths)}"
    cached = CACHE / f"{key}.pt"
    if cached.exists():
        print(f"demonstrations from {cached}")
        return torch.load(cached, weights_only=False)
    t = time.time()
    procs = [SimProcess(exe) for _ in range(min(processes, count))]
    queue = list(commands)
    running: dict[int, dict] = {}
    parts = {k: [] for k in ("global", "tokens", "enemies", "grid", "pmask", "tmask", "pick", "target", "needs",
                             "ret", "sect")}
    pairer = PairBonus(spec, 0)
    fights: list[tuple[str, list]] = []  # each Fight's Sect and build pairs, for the bonus's counts
    won = complete = 0

    def start(i):
        running[i] = queue.pop(0)
        procs[i].send(running[i])

    for i in range(len(procs)):
        start(i)
    while running:
        for i in sorted(running):
            command = running.pop(i)
            head = procs[i].receive()
            states = [procs[i].receive() for _ in range(head["demo"])]
            if queue:
                start(i)
            won += head["won"]; complete += head["complete"]
            if not states:
                continue
            g, tok, en, grid = raw_observations(states)
            parts["global"].append(g.half()); parts["tokens"].append(tok.half())
            parts["enemies"].append(en.half()); parts["grid"].append(grid.half())
            parts["pmask"].append(torch.tensor([mask(s["pickMask"]) for s in states]))
            parts["tmask"].append(torch.tensor([mask(s["targetMask"]) if s["targetMask"] else [True] * spec.target_count
                                                for s in states]))
            parts["pick"].append(torch.tensor([s["pick"] for s in states]))
            parts["target"].append(torch.tensor([s["target"] if s["target"] is not None else 0 for s in states]))
            parts["needs"].append(torch.tensor([s["target"] is not None for s in states]))
            ret, g_ret = [], 0.0
            for s in reversed(states):
                g_ret = s["reward"] + gamma * g_ret
                ret.append(g_ret)
            parts["ret"].append(torch.tensor(ret[::-1], dtype=torch.float32))
            parts["sect"].append(torch.full((len(states),), spec.vocab["path"].index(command["path"])))
            fights += [(command["path"], sorted(pairer.pairs(s))) for s in states if s["pick"] == spec.picks["fight"]]
    for p in procs:
        p.close()
    demos = {k: torch.cat(v) for k, v in parts.items()}
    demos["fights"] = fights
    demos["runs"], demos["won"], demos["complete"] = count, won, complete
    print(f"{count} Expert demonstrations, {len(demos['pick']):,} steps, {won / count:.0%} won, "
          f"{complete} complete, in {time.time() - t:.0f}s")
    CACHE.mkdir(exist_ok=True)
    torch.save(demos, cached)
    return demos


def count_pairs(demos: dict, bonus: PairBonus) -> None:
    """Counts the build pairs the demonstrations fielded, so the bonus pays only beyond them."""
    for sect, pairs in demos["fights"]:
        for p in pairs:
            bonus.counts[(sect, tuple(p))] += 1
