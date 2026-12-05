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
- `dao/model.py`: the network. It uses only what Swift can play back the same on every computer (ADR 0013): linear layers, ReLU, lookups, max and mean pooling and 3x3 convolutions over the Backpack, with no attention or softmax.
- `train.py`: masked two-step PPO.
- `export.py`: a checkpoint to the Simulator's weights file.
