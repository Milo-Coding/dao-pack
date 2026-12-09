"""Drives `Simulator --env` processes (GDD 14aa, M46 step 2). Standard library only.

One `SimProcess` is one Simulator serving one Run at a time over JSON lines. A `VecEnv` runs
several side by side: it writes a command to every process before reading any answer, so the
processes work in parallel without threads.
"""
from __future__ import annotations

import json
import os
import random
import subprocess
import sys
from dataclasses import dataclass
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
PROTOCOL = 2
OBSERVATION_VERSION = 2


def default_simulator() -> Path:
    name = "Simulator.exe" if os.name == "nt" else "Simulator"
    return REPO / ".build" / "release" / name


class EnvError(RuntimeError):
    pass


class SimProcess:
    """One `Simulator --env` process."""

    def __init__(self, exe: Path | None = None, content: str | None = None):
        exe = Path(exe or default_simulator())
        if not exe.exists():
            raise EnvError(f"{exe} not found: run `swift build -c release` first")
        args = [str(exe), "--env"] + (["--content", content] if content else [])
        self.proc = subprocess.Popen(args, cwd=REPO, stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                                     text=True, encoding="utf-8", bufsize=1)

    def send(self, command: dict) -> None:
        self.proc.stdin.write(json.dumps(command, separators=(",", ":")) + "\n")
        self.proc.stdin.flush()

    def receive(self) -> dict:
        line = self.proc.stdout.readline()
        if not line:
            raise EnvError(f"the Simulator stopped (exit code {self.proc.poll()})")
        answer = json.loads(line)
        if "error" in answer:
            raise EnvError(answer["error"])
        return answer

    def ask(self, command: dict) -> dict:
        self.send(command)
        return self.receive()

    def close(self) -> None:
        try:
            self.send({"cmd": "quit"})
            self.proc.wait(timeout=5)
        except Exception:
            self.proc.kill()


@dataclass
class Spec:
    """What `spec` answers: the sizes, the field names and the vocabularies."""
    raw: dict

    def __post_init__(self):
        r = self.raw
        if r["protocol"] != PROTOCOL:
            raise EnvError(f"the Simulator speaks protocol {r['protocol']}, this trainer {PROTOCOL}")
        if r["observationVersion"] != OBSERVATION_VERSION:
            raise EnvError(f"observation version {r['observationVersion']}, expected {OBSERVATION_VERSION}")
        self.pick_count: int = r["pickCount"]
        self.target_count: int = r["targetCount"]
        self.picks: dict = r["picks"]
        self.slots: dict = r["slots"]
        self.fields: dict = r["fields"]
        self.vocab: dict = r["vocab"]
        self.content_hash: str = r["contentHash"]
        self.cultivator_paths: dict = r["cultivatorPaths"]
        self.cells = r["columns"] * r["rows"]
        # Picks that need a target: offers, owned Items and buying a cell.
        p = self.picks
        self.needs_target = [False] * self.pick_count
        for i in range(p["offer"], p["owned"] + self.slots["owned"]):
            self.needs_target[i] = True
        self.needs_target[p["buyCell"]] = True

    def field(self, part: str, name: str) -> int:
        return self.fields[part].index(name)


def mask(bits: str) -> list[bool]:
    return [c == "1" for c in bits]


class VecEnv:
    """Several Runs played side by side, one per process. Each Run starts as a random
    Cultivator of a random Sect, from its own seed, and a new one starts when it ends.

    Seeds count up from `first_seed`, so training never sees the evaluation seeds (1 to a few
    thousand, as the Simulator's sweeps use) when `first_seed` is large.
    """

    def __init__(self, count: int, first_seed: int = 10_000_000, exe: Path | None = None,
                 cultivators: list[str] | None = None, sect_weights: dict[str, float] | None = None,
                 rng_seed: int = 0):
        """`sect_weights` picks each Run's Sect by weight (a Sect not named weighs 1, and 0 leaves
        it out), then one of its Cultivators evenly. Without it, every Cultivator is equally
        likely, so a Sect with more Cultivators plays more."""
        self.procs = [SimProcess(exe) for _ in range(count)]
        self.spec = Spec(self.procs[0].ask({"cmd": "spec"}))
        for p in self.procs[1:]:
            if p.ask({"cmd": "spec"})["contentHash"] != self.spec.content_hash:
                raise EnvError("the Simulators read different content")
        self.cultivators = cultivators or sorted(self.spec.cultivator_paths)
        self.by_sect: dict[str, list[str]] = {}
        self.sect_weights: list[tuple[str, float]] = []
        if sect_weights:
            unknown = set(sect_weights) - set(self.spec.vocab["path"])
            if unknown:
                raise EnvError(f"unknown Sect in the weights: {', '.join(sorted(unknown))}")
            for c in self.cultivators:
                self.by_sect.setdefault(self.spec.cultivator_paths[c], []).append(c)
            self.sect_weights = [(s, sect_weights.get(s, 1.0)) for s in sorted(self.by_sect)
                                 if sect_weights.get(s, 1.0) > 0]
            if not self.sect_weights:
                raise EnvError("every Sect weighs 0")
        self.next_seed = first_seed
        self.rng = random.Random(rng_seed)
        self.states: list[dict] = [None] * count
        self.starts: list[dict] = [None] * count
        for i, p in enumerate(self.procs):
            p.send(self._reset_command(i))
        for i, p in enumerate(self.procs):
            self.states[i] = p.receive()

    def _reset_command(self, i: int) -> dict:
        if self.sect_weights:
            sects, weights = zip(*self.sect_weights)
            cultivator = self.rng.choice(self.by_sect[self.rng.choices(sects, weights=weights)[0]])
        else:
            cultivator = self.rng.choice(self.cultivators)
        command = {"cmd": "reset", "seed": self.next_seed, "path": self.spec.cultivator_paths[cultivator],
                   "cultivator": cultivator}
        self.next_seed += 1
        self.starts[i] = command
        return command

    def pick_masks(self) -> list[list[bool]]:
        return [mask(s["pickMask"]) for s in self.states]

    def target_masks(self, picks: list[int]) -> list[list[bool] | None]:
        """The target mask after each env's pick, or None where the pick needs none."""
        asked = [i for i, pick in enumerate(picks) if self.spec.needs_target[pick]]
        for i in asked:
            self.procs[i].send({"cmd": "targets", "pick": picks[i]})
        out: list[list[bool] | None] = [None] * len(picks)
        for i in asked:
            out[i] = mask(self.procs[i].receive()["targetMask"])
        return out

    def step(self, picks: list[int], targets: list[int | None]):
        """Takes one action in every Run. Returns rewards, dones and, for each Run that ended,
        how it ended ({"round", "won", "cultivator"}), else None. Ended Runs start again."""
        for i, (pick, target) in enumerate(zip(picks, targets)):
            command = {"cmd": "step", "pick": pick}
            if target is not None:
                command["target"] = target
            self.procs[i].send(command)
        rewards, dones, endings = [], [], []
        restarted = []
        for i, p in enumerate(self.procs):
            s = p.receive()
            rewards.append(s["reward"])
            dones.append(s["done"])
            if s["done"]:
                endings.append({"round": s["round"], "won": s["won"], "cultivator": self.starts[i]["cultivator"]})
                p.send(self._reset_command(i))
                restarted.append(i)
            else:
                endings.append(None)
                self.states[i] = s
        for i in restarted:
            self.states[i] = self.procs[i].receive()
        return rewards, dones, endings

    def close(self) -> None:
        for p in self.procs:
            p.close()


def run_episode(proc: SimProcess, seed: int, path: str, cultivator: str | None, choose) -> dict:
    """Plays one Run to its end with `choose(state, proc) -> (pick, target)`. For evaluation."""
    command = {"cmd": "reset", "seed": seed, "path": path}
    if cultivator:
        command["cultivator"] = cultivator
    state = proc.ask(command)
    total = 0.0
    while True:
        pick, target = choose(state, proc)
        command = {"cmd": "step", "pick": pick}
        if target is not None:
            command["target"] = target
        state = proc.ask(command)
        total += state["reward"]
        if state["done"]:
            return {"round": state["round"], "won": state["won"], "return": total}


if __name__ == "__main__":
    # A quick check with random masked play: python -m dao.env [processes] [steps]
    count = int(sys.argv[1]) if len(sys.argv) > 1 else 4
    steps = int(sys.argv[2]) if len(sys.argv) > 2 else 2000
    import time
    env = VecEnv(count)
    rng = random.Random(1)
    ended = []
    t = time.perf_counter()
    for _ in range(steps // count):
        picks = [rng.choice([k for k, ok in enumerate(m) if ok]) for m in env.pick_masks()]
        tmasks = env.target_masks(picks)
        targets = [None if m is None else rng.choice([k for k, ok in enumerate(m) if ok]) for m in tmasks]
        _, _, endings = env.step(picks, targets)
        ended += [e for e in endings if e]
    dt = time.perf_counter() - t
    env.close()
    print(f"{count} processes, {steps} steps in {dt:.2f}s ({steps / dt:.0f} steps/s), {len(ended)} Runs ended,"
          f" Rounds reached {sorted(e['round'] for e in ended)[-5:]}")
