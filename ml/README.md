# Training the Learned Play Style (M46)

The design is in `docs/GDD.md` section 14aa, and the reasons for Python training with Swift playback are in ADR 0013. Run these commands in PowerShell from the repository root.

## Set up once

```powershell
swift build -c release
python -m venv ml\.venv
ml\.venv\Scripts\python -m pip install -r ml\requirements.txt
```

The PyTorch download is about 3 GB.

## Check the Simulators without PyTorch

```powershell
cd ml; python -m dao.env 14 4200; cd ..
```

This plays random actions in 14 `Simulator --env` processes and prints steps per second.

## Train

**Confirm the budget with the developer first** (GDD 14aa). `--minutes` has no default.

```powershell
ml\.venv\Scripts\python ml\train.py --minutes 20 --name smoke
```

- Runs train on seeds from 10,000,000 up. Evaluation uses seeds 1 and up, which are never trained on.
- Each Run starts as a random Cultivator of a random Sect, so one network learns every Sect.
- `ml/runs/NAME/` holds `log.csv` (one row per update), `checkpoint.pt` (saved every 10 minutes and at the end), `config.json` and `eval.json`.
- At the end, the trained network plays `--eval-runs` held-out Runs per Sect's Disciple, choosing the highest-scoring action, and prints win rate, mean Round reached and how many got past Round 6.
- `--init ml/runs/NAME/checkpoint.pt` starts from earlier weights (a fine-tune after a content change).
- `--sects sword,mage` trains only on those Sects' Cultivators. The evaluation at the end still plays every Sect, so a Sect left out shows what it forgot.
- `--sect-weights mage=2` plays each Sect by weight (a Sect not named weighs 1, and 0 leaves it out), then one of its Cultivators evenly: here Mage gets 40% of the Runs and each other Sect 20%. Without it every Cultivator is equally likely.
- Every `--select-every` minutes (default 20, 0 for none) the network plays `--select-runs` Runs (default 40) per Sect's Disciple on seeds from 1,000,000. Those seeds are neither trained on nor in the trust gate's sweep. `best-sects.pt` keeps the weights whose worst Sect trails the heuristic Expert by the fewest points on the same seeds, as the trust gate asks, and `select.csv` logs each check. A check takes about a minute, and it counts against `--minutes`.
- `best.pt` is saved whenever the win rate over the last 500 training Runs is the best so far. With `--sects` it mostly measures the strongest Sect trained, so check it with a sweep before using it.
- Weights trained on another observation version are refused: after a version change, train from scratch.
- **Copying the heuristic Expert** (on by default): first the Expert plays `--demos` Runs (default 800) on seeds from 20,000,000 through the `demo` command, cached in `ml/demos/`. The network copies its choices for `--pretrain-minutes` (default 10). PPO then keeps a pull toward them, weighted `--imitate` (default 0.2) and fading to 0 over `--imitate-fade` of the PPO time (default 1.0, all of it). `--demos 0` trains from scratch as before. 800 demonstrations take about 3 minutes the first time and about 2.5 GB of memory.
- **Exploration bonus:** at each Fight, every two Items touching in the Backpack are a build pair, and each pays `--pair-bonus / sqrt(n)` (default 0.01), where n counts how often that Sect has fielded the pair. The demonstrations' pairs are counted first. `--pair-bonus 0` turns it off. The bonus is part of the training reward only, and `log.csv` shows it per Run.
- `--minutes` is wall-clock time from the start: the demonstrations, the copying and the checks all count.

## Export for the Simulator

```powershell
ml\.venv\Scripts\python ml\export.py ml\runs\NAME\checkpoint.pt Sources\Simulator\learned-expert.json
.build\release\Simulator.exe --path all --style learned-expert --runs 400
```

The Simulator plays the network in Swift (ADR 0013), choosing the highest-scoring action, and warns if it was trained on other content. Add `--checks 6` to the export to include a few observations with PyTorch's scores, then check that Swift gives the same scores:

```powershell
$env:DAO_LEARNED_WEIGHTS = "Sources\Simulator\learned-expert.json"; swift test --filter LearnedNetworkTests
```

`python ml/export.py --tiny Tests/GameCoreTests/Fixtures/learned-tiny.json` rewrites the small random network the Swift tests use. Only do this when the observation version changes.

## Files

- `dao/env.py`: the `Simulator --env` processes, standard library only.
- `dao/demos.py`: the heuristic Expert's demonstrations.
- `dao/explore.py`: the build-pair exploration bonus.
- `dao/model.py`: the network. It uses only what Swift can play back the same on every computer (ADR 0013): linear layers, ReLU, lookups, max and mean pooling and 3x3 convolutions over the Backpack, with no attention or softmax.
- `train.py`: masked two-step PPO.
- `export.py`: a checkpoint to the Simulator's weights file.
