"""Exports a trained network for the Simulator's Swift playback (GDD 14aa, M46 step 3, ADR 0013).

    python ml/export.py ml/runs/NAME/checkpoint.pt Sources/Simulator/learned-expert.json
    python ml/export.py --tiny Tests/GameCoreTests/Fixtures/learned-tiny.json

The weights file is JSON, format 1:
- `observationVersion`, `contentHash`, `width`, `rounds`, the slot counts and the grid size;
- `fields`: every observation field as the network was trained on it, by part;
- `layout`: the observation fields the network reads, by name, split as `dao.model.Batcher`
  splits them, so the Swift playback reads the same numbers whatever order the fields come in;
- `vocab`: the ids each lookup table was trained on, so a renamed, added or removed Item, enemy,
  Cultivator or Boon is looked up by id (an unknown one reads row 0, "none");
- `tensors`: every weight of `Policy` except the value head, as PyTorch shapes them, each a
  base64 string of little-endian float32.

`--tiny` writes a small random network (width 8, 1 round) for the Swift tests instead, with
`checks`: a few observations from real Runs and the logits PyTorch gives for them, which the
Swift playback must match.
"""
from __future__ import annotations

import argparse
import base64
import json
import random
import struct
import sys
from pathlib import Path

import torch

sys.path.insert(0, str(Path(__file__).resolve().parent))
from dao.env import SimProcess, Spec, mask  # noqa: E402
from dao.model import GLOBAL_CATEGORICAL, OPTION_FIELDS, Batcher, Policy  # noqa: E402

FORMAT = 1


def layout(spec: Spec) -> dict:
    """The observation fields each input of the network reads, by name (see `Batcher`)."""
    b = Batcher(spec, torch.device("cpu"))
    f = spec.fields
    g, t, e, gr = f["global"], f["token"], f["enemy"], f["grid"]
    options = [g[i] for i in b.g_options]
    return {
        "globalNumeric": [g[i] for i in b.g_num],
        "globalCategorical": [g[i] for i in b.g_cat],
        "options": [options[k:k + OPTION_FIELDS] for k in range(0, len(options), OPTION_FIELDS)],
        "tokenNumeric": [t[i] for i in b.t_num],
        "tokenItem": t[b.t_item],
        "enemyNumeric": [e[i] for i in b.e_num],
        "enemyEnemy": e[b.e_enemy],
        "enemyRival": e[b.e_rival],
        "gridNumeric": [gr[i] for i in b.c_num],
        "gridSlot": gr[b.c_slot],
    }


def floats(t: torch.Tensor) -> str:
    values = t.detach().cpu().float().contiguous().view(-1).tolist()
    return base64.b64encode(struct.pack(f"<{len(values)}f", *values)).decode("ascii")


def weights_file(policy: Policy, spec: Spec, content_hash: str, width: int, rounds: int, note: str) -> dict:
    assert GLOBAL_CATEGORICAL == ["region", "path", "cultivator", "encounter", "boonOffer0", "boonOffer1", "boonOffer2"]
    r = spec.raw
    tensors = {name: {"shape": list(t.shape), "data": floats(t)}
               for name, t in policy.state_dict().items() if not name.startswith("value.")}
    return {
        "format": FORMAT, "note": note, "observationVersion": r["observationVersion"], "contentHash": content_hash,
        "width": width, "rounds": rounds, "columns": r["columns"], "rows": r["rows"],
        "slots": spec.slots, "pickCount": spec.pick_count, "targetCount": spec.target_count,
        "fields": spec.fields, "layout": layout(spec), "vocab": spec.vocab, "tensors": tensors,
    }


def checks(policy: Policy, spec: Spec, count: int, rng: random.Random) -> list[dict]:
    """Observations from Runs played at random, with PyTorch's logits for each: the pick
    logits, and the target logits for the highest open pick that needs a target."""
    batcher = Batcher(spec, torch.device("cpu"))
    sim = SimProcess()
    out = []
    try:
        paths = spec.vocab["path"]
        seed = 1
        while len(out) < count:
            state = sim.ask({"cmd": "reset", "seed": seed, "path": paths[seed % len(paths)]})
            seed += 1
            # Keep a state now and then, from shops with Items owned, Encounters and Boons.
            for step in range(400):
                pm = mask(state["pickMask"])
                if step % 37 == 11 and len(out) < count:
                    x = policy.encode(batcher([state]))
                    picks = policy.pick_logits(x)[0]
                    open_picks = [i for i, m in enumerate(pm) if m]
                    best = max(open_picks, key=lambda i: picks[i].item())
                    check = {"obs": state["obs"], "pickMask": state["pickMask"], "pickLogits": picks.tolist()}
                    with_target = [i for i in open_picks if spec.needs_target[i]]
                    if with_target:
                        p = max(with_target, key=lambda i: picks[i].item())
                        check["targetPick"] = p
                        check["targetLogits"] = policy.target_logits(x, torch.tensor([p]))[0].tolist()
                    check["bestPick"] = best
                    out.append(check)
                open_picks = [i for i, m in enumerate(pm) if m]
                pick = rng.choice(open_picks)
                command = {"cmd": "step", "pick": pick}
                if spec.needs_target[pick]:
                    tm = mask(sim.ask({"cmd": "targets", "pick": pick})["targetMask"])
                    command["target"] = rng.choice([i for i, m in enumerate(tm) if m])
                state = sim.ask(command)
                if state["done"]:
                    break
    finally:
        sim.close()
    return out


def main():
    a = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    a.add_argument("checkpoint", nargs="?", type=Path, help="ml/runs/NAME/checkpoint.pt")
    a.add_argument("out", type=Path)
    a.add_argument("--tiny", action="store_true", help="a small random network with checks, for the Swift tests")
    a.add_argument("--checks", type=int, help="observations with PyTorch's scores, for the Swift test to match "
                   "(default 6 with --tiny, else none; needs a release Simulator on the same content)")
    args = a.parse_args()

    with torch.no_grad():
        if args.tiny:
            torch.manual_seed(46)
            sim = SimProcess()
            spec = Spec(sim.ask({"cmd": "spec"}))
            sim.close()
            width, rounds = 8, 1
            policy = Policy(spec, width, rounds)
            # Wider random weights than PyTorch's defaults, so the checks test real numbers.
            for p in policy.parameters():
                p.mul_(3)
            data = weights_file(policy, spec, spec.content_hash, width, rounds,
                                "Random weights for the Swift tests (ml/export.py --tiny).")
            data["checks"] = checks(policy, spec, 6 if args.checks is None else args.checks, random.Random(46))
        else:
            if args.checkpoint is None:
                a.error("give a checkpoint, or --tiny")
            saved = torch.load(args.checkpoint, map_location="cpu", weights_only=False)
            spec = Spec(saved["spec"])
            width, rounds = saved["width"], saved["rounds"]
            policy = Policy(spec, width, rounds)
            policy.load_state_dict(saved["model"])
            data = weights_file(policy, spec, saved["contentHash"], width, rounds,
                                f"{args.checkpoint.parent.name}, {saved.get('steps', 0):,} training steps.")
            if args.checks:
                data["checks"] = checks(policy, spec, args.checks, random.Random(46))
    args.out.parent.mkdir(parents=True, exist_ok=True)
    args.out.write_text(json.dumps(data, separators=(",", ":")) + "\n")
    count = sum(t.numel() for n, t in policy.state_dict().items() if not n.startswith("value."))
    print(f"wrote {args.out}: {count:,} weights, width {width}, {rounds} rounds, content {data['contentHash']}")


if __name__ == "__main__":
    main()
