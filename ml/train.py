"""Trains the Learned Play Style with masked, two-step PPO (GDD 14aa, M46 step 2).

    python ml/train.py --minutes 20 --name smoke

`--minutes` is required and has no default: the developer confirms the budget before every
training (GDD 14aa). Runs train on seeds from 10,000,000 up, so evaluation seeds (1 up, which
the Simulator's sweeps also use) are never trained on. Checkpoints and logs go to ml/runs/NAME/.

Every `--select-every` minutes the network plays `--select-runs` Runs per Sect's Disciple on the
selection seeds (1,000,000 up: neither trained on nor in the trust gate's sweep), and
`best-sects.pt` keeps the weights whose worst Sect is closest to the heuristic Expert on the
same seeds, as the trust gate asks.

With `--demos N` (the default), the heuristic Expert first plays N Runs on seeds from 20,000,000,
the network copies its choices for `--pretrain-minutes`, and PPO then keeps a pull toward them
(`--imitate`) that fades to nothing over `--imitate-fade` of the remaining time. Each Fight earns
an exploration bonus for build pairs the Sect has seldom fielded (`--pair-bonus`, dao/explore.py).
The demonstrations, the copying and the checks all count against `--minutes`.
"""
from __future__ import annotations

import argparse
import collections
import csv
import json
import math
import random
import re
import subprocess
import sys
import time
from pathlib import Path

import torch
import torch.nn.functional as F
from torch.distributions import Categorical

sys.path.insert(0, str(Path(__file__).resolve().parent))
from dao.demos import collect, count_pairs  # noqa: E402
from dao.env import REPO, SimProcess, Spec, VecEnv, default_simulator, mask  # noqa: E402
from dao.explore import PairBonus  # noqa: E402
from dao.model import Batcher, Policy, masked  # noqa: E402

RUNS = Path(__file__).resolve().parent / "runs"
SELECTION_SEED = 1_000_000


def parse_args():
    a = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    a.add_argument("--minutes", type=float, required=True, help="training budget (confirmed by the developer)")
    a.add_argument("--name", default=time.strftime("%Y%m%d-%H%M%S"))
    a.add_argument("--envs", type=int, default=14, help="Simulator processes")
    a.add_argument("--steps", type=int, default=256, help="steps per process per update")
    a.add_argument("--lr", type=float, default=3e-4)
    a.add_argument("--epochs", type=int, default=4)
    a.add_argument("--minibatch", type=int, default=896)
    a.add_argument("--gamma", type=float, default=0.997)
    a.add_argument("--lam", type=float, default=0.95)
    a.add_argument("--clip", type=float, default=0.2)
    a.add_argument("--entropy", type=float, default=0.01)
    a.add_argument("--value-coef", type=float, default=0.5)
    a.add_argument("--width", type=int, default=128)
    a.add_argument("--rounds", type=int, default=3)
    a.add_argument("--init", type=Path, help="start from this checkpoint (a fine-tune)")
    a.add_argument("--sects", help="train only on these Sects, comma-separated (fine-tune a lagging Sect); "
                                   "the evaluation still plays every Sect")
    a.add_argument("--sect-weights", help="how often each Sect is played, e.g. mage=2 (a Sect not named "
                                          "weighs 1, 0 leaves it out); without it every Cultivator is equally likely")
    a.add_argument("--select-every", type=float, default=20,
                   help="minutes between per-Sect checks on the selection seeds (0 for none)")
    a.add_argument("--select-runs", type=int, default=40, help="Runs per Sect's Disciple in each check")
    a.add_argument("--eval-runs", type=int, default=25, help="held-out Runs per Sect's Disciple at the end")
    a.add_argument("--seed", type=int, default=0)
    a.add_argument("--demos", type=int, default=800,
                   help="heuristic Expert Runs to copy (0 for none); cached in ml/demos/")
    a.add_argument("--pretrain-minutes", type=float, default=10, help="minutes copying the Expert before PPO")
    a.add_argument("--imitate", type=float, default=0.2, help="weight of the pull toward the Expert in PPO at the start")
    a.add_argument("--imitate-fade", type=float, default=1.0,
                   help="share of the PPO time over which the pull fades to 0")
    a.add_argument("--demo-batch", type=int, default=256, help="demonstration steps per PPO minibatch")
    a.add_argument("--pair-bonus", type=float, default=0.01,
                   help="exploration bonus per build pair at a Fight, divided by the square root of its count (0 for none)")
    return a.parse_args()


def sample(policy: Policy, x, pick_mask: torch.Tensor, env: VecEnv, spec: Spec, device, greedy=False):
    """Picks for every row, the target masks the Simulators give for them, then targets."""
    dist = Categorical(logits=masked(policy.pick_logits(x), pick_mask))
    picks = dist.probs.argmax(-1) if greedy else dist.sample()
    logp = dist.log_prob(picks)
    pick_list = picks.tolist()
    tmasks = env.target_masks(pick_list)
    needs = torch.tensor([m is not None for m in tmasks], device=device)
    tmask = torch.tensor([m if m is not None else [True] * spec.target_count for m in tmasks], device=device)
    tdist = Categorical(logits=masked(policy.target_logits(x, picks), tmask))
    targets = tdist.probs.argmax(-1) if greedy else tdist.sample()
    logp = logp + torch.where(needs, tdist.log_prob(targets), torch.zeros_like(logp))
    target_list = [t if n else None for t, n in zip(targets.tolist(), needs.tolist())]
    return picks, targets, needs, tmask, logp, pick_list, target_list


def evaluate(policy: Policy, spec: Spec, batcher: Batcher, device, runs_per_path: int, exe=None,
             first_seed: int = 1) -> dict:
    """Greedy play on held-out seeds from `first_seed`, as each Sect's Disciple, in parallel."""
    jobs = [(path, seed) for path in spec.vocab["path"] for seed in range(first_seed, first_seed + runs_per_path)]
    procs = [SimProcess(exe) for _ in range(min(14, len(jobs)))]
    results = collections.defaultdict(list)
    states: dict[int, dict] = {}
    running: dict[int, tuple] = {}
    queue = list(jobs)

    def start(i):
        path, seed = queue.pop(0)
        running[i] = (path, seed)
        states[i] = procs[i].ask({"cmd": "reset", "seed": seed, "path": path})

    for i in range(len(procs)):
        if queue:
            start(i)
    policy.eval()
    with torch.no_grad():
        while running:
            ids = sorted(running)
            x = policy.encode(batcher([states[i] for i in ids]))
            pmask = torch.tensor([mask(states[i]["pickMask"]) for i in ids], device=device)
            picks = masked(policy.pick_logits(x), pmask).argmax(-1)
            pick_list = picks.tolist()
            need = [spec.needs_target[p] for p in pick_list]
            for i, p, n in zip(ids, pick_list, need):
                if n:
                    procs[i].send({"cmd": "targets", "pick": p})
            tm = [mask(procs[i].receive()["targetMask"]) if n else [True] * spec.target_count for i, n in zip(ids, need)]
            targets = masked(policy.target_logits(x, picks), torch.tensor(tm, device=device)).argmax(-1).tolist()
            for i, p, t, n in zip(ids, pick_list, targets, need):
                command = {"cmd": "step", "pick": p}
                if n:
                    command["target"] = t
                procs[i].send(command)
            for i in ids:
                s = procs[i].receive()
                if s["done"]:
                    path, seed = running.pop(i)
                    results[path].append({"seed": seed, "round": s["round"], "won": s["won"]})
                    if queue:
                        start(i)
                else:
                    states[i] = s
    for p in procs:
        p.close()
    policy.train()
    report = {}
    for path, rs in sorted(results.items(), key=lambda kv: spec.vocab["path"].index(kv[0])):
        report[path] = {"runs": len(rs), "win": sum(r["won"] for r in rs) / len(rs),
                        "meanRound": sum(r["round"] for r in rs) / len(rs),
                        "pastRound6": sum(r["round"] > 6 or r["won"] for r in rs) / len(rs)}
    return report


def expert_win_rates(first_seed: int, runs: int) -> dict[str, float]:
    """The heuristic Expert's win rate per Sect's Disciple on the same seeds, from a Simulator
    sweep (its table: a row per Sect, the win rate in percent)."""
    out = subprocess.run([str(default_simulator()), "--path", "all", "--style", "expert", "--runs", str(runs),
                          "--seed", str(first_seed)], cwd=REPO, capture_output=True, text=True, check=True).stdout
    rates = {}
    for line in out.splitlines():
        m = re.fullmatch(r"(\w+)\s+([\d.]+)\s+[\d.]+", line.strip())
        if m and m.group(1) not in rates:
            rates[m.group(1)] = float(m.group(2)) / 100
    return rates


def parse_weights(text: str | None) -> dict[str, float] | None:
    if not text:
        return None
    weights = {}
    for part in text.split(","):
        name, _, value = part.partition("=")
        weights[name.strip()] = float(value)
    return weights


def main():
    args = parse_args()
    start = time.time()  # the budget is wall-clock time from here
    random.seed(args.seed)
    torch.manual_seed(args.seed)
    device = torch.device("cuda" if torch.cuda.is_available() else "cpu")
    torch.backends.cuda.matmul.allow_tf32 = True
    torch.backends.cudnn.allow_tf32 = True
    out = RUNS / args.name
    out.mkdir(parents=True, exist_ok=True)

    cultivators = None
    if args.sects:
        sects = [s.strip() for s in args.sects.split(",") if s.strip()]
        probe = VecEnv(1)
        unknown = [s for s in sects if s not in probe.spec.vocab["path"]]
        cultivators = sorted(c for c, p in probe.spec.cultivator_paths.items() if p in sects)
        probe.close()
        if unknown or not cultivators:
            raise SystemExit(f"unknown Sect in --sects: {', '.join(unknown) or args.sects}")
    env = VecEnv(args.envs, cultivators=cultivators, sect_weights=parse_weights(args.sect_weights), rng_seed=args.seed)
    if env.sect_weights:
        total = sum(w for _, w in env.sect_weights)
        print("Sect mix: " + ", ".join(f"{s} {w / total:.0%}" for s, w in env.sect_weights))
    spec = env.spec
    expert = {}
    if args.select_every > 0:
        expert = expert_win_rates(SELECTION_SEED, args.select_runs)
        if set(expert) != set(spec.vocab["path"]):
            raise SystemExit(f"could not read the heuristic Expert's sweep (got {sorted(expert)})")
        print("heuristic Expert on the selection seeds: " + ", ".join(f"{s} {r:.0%}" for s, r in expert.items()))
    batcher = Batcher(spec, device)
    policy = Policy(spec, args.width, args.rounds).to(device)
    optimizer = torch.optim.Adam(policy.parameters(), lr=args.lr, eps=1e-5)
    if args.init:
        saved = torch.load(args.init, map_location=device, weights_only=False)
        policy.load_state_dict(saved["model"])
        if saved.get("contentHash") != spec.content_hash:
            print(f"note: {args.init} was trained on other content; fine-tuning on {spec.content_hash}")
    params = sum(p.numel() for p in policy.parameters())
    print(f"device {device}, {params:,} parameters, {args.envs} Simulators, content {spec.content_hash}")
    (out / "config.json").write_text(json.dumps({**{k: str(v) for k, v in vars(args).items()},
                                                 "contentHash": spec.content_hash, "parameters": params}, indent=2))

    def save(tag="checkpoint"):
        torch.save({"model": policy.state_dict(), "optimizer": optimizer.state_dict(), "spec": spec.raw,
                    "contentHash": spec.content_hash, "width": args.width, "rounds": args.rounds,
                    "steps": total_steps}, out / f"{tag}.pt")

    log = open(out / "log.csv", "w", newline="")
    writer = csv.writer(log)
    writer.writerow(["minutes", "steps", "updates", "runs", "meanRound", "pastRound6", "winRate",
                     "meanReturn", "policyLoss", "valueLoss", "entropy", "stepsPerSecond", "pull", "copyMatch",
                     "bonusPerRun"])
    endings = collections.deque(maxlen=500)
    returns = collections.deque(maxlen=500)
    running_return = [0.0] * args.envs
    total_steps, updates, runs = 0, 0, 0
    best_win = -1.0
    best_gap = -math.inf
    select_log = open(out / "select.csv", "w", newline="")
    select_writer = csv.writer(select_log)
    select_writer.writerow(["minutes", "steps"] + [f"{s}Win" for s in spec.vocab["path"]] + ["worstGap"])

    def select(minutes: float):
        """Plays the selection seeds and keeps the weights whose worst Sect trails the heuristic
        Expert least, in win-rate points."""
        nonlocal best_gap
        report = evaluate(policy, spec, batcher, device, args.select_runs, first_seed=SELECTION_SEED)
        gap = min(report[s]["win"] - expert[s] for s in spec.vocab["path"])
        select_writer.writerow([f"{minutes:.2f}", total_steps] + [f"{report[s]['win']:.3f}" for s in spec.vocab["path"]]
                               + [f"{gap:.3f}"])
        select_log.flush()
        kept = gap > best_gap
        if kept:
            best_gap = gap
            save("best-sects")
        print("  selection: " + "  ".join(f"{s} {report[s]['win']:.0%}" for s in spec.vocab["path"])
              + f"  worst gap {gap * 100:+.0f} points" + ("  (kept)" if kept else ""), flush=True)
    budget = args.minutes * 60

    # The heuristic Expert's demonstrations: copy them first, then keep a fading pull in PPO.
    demos = None
    pair_bonus = PairBonus(spec, args.pair_bonus)
    if args.demos > 0:
        demos = collect(spec, args.demos, args.gamma, cultivators=cultivators)
        count_pairs(demos, pair_bonus)
        demo_size = len(demos["pick"])

    def imitation(n: int):
        """Cross-entropy toward the Expert's pick and target on `n` random demonstration steps,
        the value error against its returns, and how often the top pick is the Expert's."""
        idx = torch.randint(0, demo_size, (n,))
        x = policy.encode(batcher.split(demos["global"][idx], demos["tokens"][idx], demos["enemies"][idx],
                                        demos["grid"][idx]))
        picks = demos["pick"][idx].to(device)
        needs = demos["needs"][idx].to(device).float()
        pl = masked(policy.pick_logits(x), demos["pmask"][idx].to(device))
        tl = masked(policy.target_logits(x, picks), demos["tmask"][idx].to(device))
        loss = F.cross_entropy(pl, picks) + (needs * F.cross_entropy(tl, demos["target"][idx].to(device),
                                                                      reduction="none")).mean()
        value_loss = F.mse_loss(policy.values(x), demos["ret"][idx].to(device))
        return loss, value_loss, (pl.argmax(-1) == picks).float().mean().item()

    if demos is not None and args.pretrain_minutes > 0:
        t = time.time()
        steps = 0
        policy.train()
        while time.time() - t < args.pretrain_minutes * 60 and time.time() - start < budget:
            loss, value_loss, acc = imitation(args.minibatch)
            optimizer.zero_grad()
            (loss + args.value_coef * value_loss).backward()
            torch.nn.utils.clip_grad_norm_(policy.parameters(), 0.5)
            optimizer.step()
            steps += 1
            if steps % 200 == 0:
                print(f"  copying the Expert: {steps} batches  loss {loss.item():.3f}  value {value_loss.item():.4f}"
                      f"  top pick matches {acc:.0%}", flush=True)
        print(f"copied the Expert for {(time.time() - t) / 60:.1f} min ({steps} batches)", flush=True)
        if args.select_every > 0:
            select((time.time() - start) / 60)

    ppo_start = last_save = last_select = time.time()
    fade = max(1e-9, args.imitate_fade * (start + budget - ppo_start))
    bonus_total = 0.0
    N, T = args.envs, args.steps

    states = env.states
    while time.time() - start < budget:
        # Roll out T steps in every Simulator.
        buf = collections.defaultdict(list)
        policy.eval()
        t0 = time.time()
        with torch.no_grad():
            for _ in range(T):
                obs = batcher(env.states)
                pmask = torch.tensor(env.pick_masks(), device=device)
                x = policy.encode(obs)
                value = policy.values(x)
                picks, targets, needs, tmask, logp, pick_list, target_list = sample(policy, x, pmask, env, spec, device)
                bonuses = [pair_bonus.bonus(env.states[i], env.starts[i]["path"]) if p == spec.picks["fight"] else 0.0
                           for i, p in enumerate(pick_list)]
                rewards, dones, ends = env.step(pick_list, target_list)
                bonus_total += sum(bonuses)
                rewards = [r + b for r, b in zip(rewards, bonuses)]
                for k, v in obs.items():
                    buf[k].append(v)
                buf["pmask"].append(pmask); buf["tmask"].append(tmask); buf["picks"].append(picks)
                buf["targets"].append(targets); buf["needs"].append(needs); buf["logp"].append(logp)
                buf["value"].append(value)
                buf["reward"].append(torch.tensor(rewards, device=device, dtype=torch.float32))
                buf["done"].append(torch.tensor(dones, device=device, dtype=torch.float32))
                for i, (r, e) in enumerate(zip(rewards, ends)):
                    running_return[i] += r
                    if e:
                        endings.append(e); returns.append(running_return[i]); running_return[i] = 0.0
                        runs += 1
            last_value = policy.values(policy.encode(batcher(env.states)))
        total_steps += N * T
        rollout_seconds = time.time() - t0

        # Advantages (GAE).
        reward = torch.stack(buf["reward"]); done = torch.stack(buf["done"]); value = torch.stack(buf["value"])
        adv = torch.zeros_like(reward)
        gae = torch.zeros(N, device=device)
        for t in reversed(range(T)):
            next_value = last_value if t == T - 1 else value[t + 1]
            delta = reward[t] + args.gamma * next_value * (1 - done[t]) - value[t]
            gae = delta + args.gamma * args.lam * (1 - done[t]) * gae
            adv[t] = gae
        ret = adv + value

        flat = {k: torch.cat(v) if v[0].dim() > 1 else torch.stack(v).reshape(-1)
                for k, v in buf.items() if k not in ("reward", "done", "value")}
        for k in ("pmask", "tmask"):
            flat[k] = torch.cat(buf[k])
        flat["adv"] = adv.reshape(-1); flat["ret"] = ret.reshape(-1)
        size = N * T

        # PPO updates.
        policy.train()
        stats = collections.defaultdict(list)
        pull = args.imitate * max(0.0, 1 - (time.time() - ppo_start) / fade) if demos is not None else 0.0
        for _ in range(args.epochs):
            order = torch.randperm(size, device=device)
            for s in range(0, size, args.minibatch):
                idx = order[s:s + args.minibatch]
                b = {k: v[idx] for k, v in flat.items()}
                x = policy.encode(b)
                pdist = Categorical(logits=masked(policy.pick_logits(x), b["pmask"]))
                tdist = Categorical(logits=masked(policy.target_logits(x, b["picks"]), b["tmask"]))
                needs = b["needs"].float()
                logp = pdist.log_prob(b["picks"]) + needs * tdist.log_prob(b["targets"])
                entropy = (pdist.entropy() + needs * tdist.entropy()).mean()
                a = b["adv"]
                a = (a - a.mean()) / (a.std() + 1e-8)
                ratio = torch.exp(logp - b["logp"])
                policy_loss = -torch.min(ratio * a, ratio.clamp(1 - args.clip, 1 + args.clip) * a).mean()
                value_loss = F.mse_loss(policy.values(x), b["ret"])
                loss = policy_loss + args.value_coef * value_loss - args.entropy * entropy
                if pull > 0:
                    copy_loss, _, acc = imitation(args.demo_batch)
                    loss = loss + pull * copy_loss
                    stats["copy"].append(acc)
                optimizer.zero_grad()
                loss.backward()
                torch.nn.utils.clip_grad_norm_(policy.parameters(), 0.5)
                optimizer.step()
                stats["policy"].append(policy_loss.item()); stats["value"].append(value_loss.item())
                stats["entropy"].append(entropy.item())
        updates += 1

        minutes = (time.time() - start) / 60
        if endings:
            mean_round = sum(e["round"] for e in endings) / len(endings)
            past6 = sum(e["round"] > 6 or e["won"] for e in endings) / len(endings)
            win = sum(e["won"] for e in endings) / len(endings)
            mean_ret = sum(returns) / len(returns)
        else:
            mean_round = past6 = win = mean_ret = 0.0
        sps = N * T / max(1e-9, rollout_seconds)
        row = [f"{minutes:.2f}", total_steps, updates, runs, f"{mean_round:.2f}", f"{past6:.3f}", f"{win:.3f}",
               f"{mean_ret:.3f}", f"{sum(stats['policy']) / len(stats['policy']):.4f}",
               f"{sum(stats['value']) / len(stats['value']):.4f}", f"{sum(stats['entropy']) / len(stats['entropy']):.3f}",
               f"{sps:.0f}", f"{pull:.3f}",
               f"{sum(stats['copy']) / len(stats['copy']):.3f}" if stats["copy"] else "",
               f"{bonus_total / max(1, runs):.3f}"]
        writer.writerow(row); log.flush()
        print(f"{minutes:6.1f} min  {total_steps:>9,} steps  {runs:>6} Runs  mean Round {mean_round:5.2f}  "
              f"past 6 {past6:5.1%}  won {win:5.1%}  entropy {row[10]}  {sps:.0f} steps/s"
              + (f"  pull {pull:.2f} matches {row[13]}" if pull > 0 else "")
              + (f"  bonus/Run {row[14]}" if args.pair_bonus > 0 else ""), flush=True)
        # The best rolling win rate over a full window of Runs also goes to best.pt, since the
        # latest weights can be on a slide (the first full training lost a quarter of its wins
        # in its last minutes).
        if len(endings) == endings.maxlen and win > best_win:
            best_win = win
            save("best")
        if time.time() - last_save > 600:
            save(); last_save = time.time()
        # The checks count against the budget: it is wall-clock time.
        if args.select_every > 0 and time.time() - last_select >= args.select_every * 60:
            select(minutes)
            last_select = time.time()

    save()
    if args.select_every > 0:
        select((time.time() - start) / 60)
    select_log.close()
    env.close()
    log.close()
    print(f"trained {total_steps:,} steps in {(time.time() - start) / 60:.1f} min; evaluating on held-out seeds...")
    report = evaluate(policy, spec, batcher, device, args.eval_runs)
    (out / "eval.json").write_text(json.dumps(report, indent=2))
    for path, r in report.items():
        print(f"  {path:10s} {r['runs']} Runs  won {r['win']:5.1%}  mean Round {r['meanRound']:5.2f}  past Round 6 {r['pastRound6']:5.1%}")


if __name__ == "__main__":
    main()
