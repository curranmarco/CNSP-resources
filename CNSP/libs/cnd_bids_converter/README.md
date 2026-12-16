# cnd_bids_converter

Convert brain recordings between **CND** (the format the CNSP analysis scripts use)
and **BIDS** (the community standard, e.g. OpenNeuro), through MNE-Python.

- **CND → BIDS**: share a CNSP dataset in the standard format.
- **BIDS → CND**: analyse any BIDS EEG dataset with the CNSP scripts.
- **Speech envelope**: if the BIDS dataset has the audio, compute the envelope the
  CNSP way and add it to `dataStim.mat`.

Three ways to use it:
1. **Two ready-made scripts** (simplest): `bids2cnd.py` downloads a dataset from
   OpenNeuro and converts it; `cnd2bids.py` does the reverse. Set a few values at
   the top, run one command.
2. **The MNE viewer**: open a dataset, look at it, click *Save as CND* or *Save as BIDS*.
3. **One command at a time** in the terminal, for full control.

EEG only (MEG and fNIRS are not supported yet).

---

## Install (once)

You need Python 3.10+ and [uv](https://docs.astral.sh/uv/), which installs everything
else.

```bash
# macOS:   brew install uv
# others:  see https://docs.astral.sh/uv/getting-started/installation/

cd CNSP/libs/cnd_bids_converter
uv sync --locked --extra bids --extra download --extra gui
uv run cnd-mne --help          # should list: gui, browse, inspect, verify-dataset, to-bids, from-bids, compare-bids
```

Run every command below from this folder (`CNSP/libs/cnd_bids_converter`).

---

## Quick start: the example dataset

The repository includes one converted subject, ready for MATLAB:
`CNSP/datasets/ds004408/` (OpenNeuro ds004408, natural speech, sub-004, runs 1–2).
To see what the analysis gives, open
`CNSP/standardAnalysisScripts/CNSP2025_convertedDataExample.m` in MATLAB and run it:
nothing to change. It checks the files, does the CNSP preprocessing and forward TRF,
makes the result figures with Evander's functions, and compares the subject with the
same person in the lab's own CND. For your own dataset, use
`CNSP2025_convertedDataAnalysis.m` (same steps, settings at the top).

## Option 1: the scripts (download, convert, analyse)

**Add a BIDS dataset (or more subjects) in three steps:**

1. Open `bids2cnd.py` and set the values at the top:

   ```python
   datasetName = "ds004408"   # folder in CNSP/datasets/ for the CND files
   openneuroID = "ds004408"   # OpenNeuro dataset to download, or None if you have it already
   bidsFolder  = None         # where the BIDS dataset is (or goes); None = CNSP/datasets/<datasetName>/bids/
   subjects    = ["004"]      # BIDS subject labels, or "all"
   task        = "listening"  # BIDS task label (as in _task-<label>_ in the file names)
   runs        = [1, 2]       # runs to download, or "all"
   ```

2. Run it:

   ```bash
   uv run --extra bids --extra download python bids2cnd.py
   ```

   It downloads only the subjects and runs you asked for (files already there are
   skipped), converts each subject and writes `CNSP/datasets/<datasetName>/dataCND/`.
   It prints what each subject contains (trials, channels, unit, electrode positions,
   stimulus features) and any warning about the dataset.

3. In MATLAB, set `datasetName` in `CNSP2025_convertedDataAnalysis.m` to the same name
   and run it.

Three more settings in `bids2cnd.py` make up for datasets that are stored incorrectly
or incompletely (see [Problems in datasets](#problems-in-datasets-not-in-the-converter)):
`audio`, `montage` and `storedUnit`. Set them to `None` when the dataset does not need
them; the converter warns when it does.

If the subjects heard different stimuli, or the same stimuli in a different order, the
script writes one `dataStim<N>.mat` per subject instead of a shared `dataStim.mat`
(both are valid CND, and the CNSP scripts read both).

**CND → BIDS** (e.g. to share a lab dataset): set `datasetName`, `subjects` and `task`
at the top of `cnd2bids.py`, then

```bash
uv run --extra bids python cnd2bids.py
```

It writes `CNSP/datasets/<datasetName>/bids/`, reads every subject back and checks the
round trip (`round trip passed`).

---

## Option 2: the MNE viewer

```bash
uv run cnd-mne browse ../../datasets/LalorNatSpeech/dataCND --subject 10   # open a CND subject
uv run cnd-mne browse /path/to/bids --subject 001 --task listening        # open a BIDS subject
```

This opens MNE's own data viewer with four extra buttons in the toolbar:

| Button | What it does |
|---|---|
| **Open CND…** | Pick a `dataSubX.mat`. Give the unit if the file has none (e.g. `uV`) and, for scalp maps, apply the EEGLAB electrode positions. |
| **Open BIDS…** | Pick a BIDS EEG file. Events show up as coloured markers. |
| **Save as BIDS…** | Asks for the subject, task, mains frequency (50/60 Hz). Writes every trial as a BIDS run, with stimulus features, events, electrode positions and the bad channels you clicked in the viewer. |
| **Save as CND…** | Asks for the subject and unit. Writes `dataSubX.mat` and `dataStim.mat`. |

Tips:
- Click a channel trace to mark it bad (it turns grey). *Save as BIDS* keeps it;
  CND has no field for bad channels.
- If a BIDS dataset types its channels as `n/a`, *Save as CND* asks you to confirm
  they are EEG.

---

## Option 3: one command at a time

The scripts above run these commands for you.

**CND → BIDS** (`--verify` reads the BIDS back and compares it with the CND):

```bash
uv run cnd-mne to-bids ../../datasets/LalorNatSpeech/dataCND --subject 10 \
  --bids-root ~/bids/LalorNatSpeech --task natspeech \
  --neural-unit uV --line-freq 50 --montage eeglab --coordinate-scale 0.095 --verify
```

**BIDS → CND** (any BIDS EEG dataset, e.g. from OpenNeuro):

```bash
uv run cnd-mne from-bids /path/to/ds004574 --subject 001 --task Oddball \
  --output ../../datasets/ds004574/dataCND
```

**BIDS → CND with the speech envelope** (when the dataset has the audio):

```bash
uv run cnd-mne from-bids /path/to/ds004408 --subject 001 --task listening \
  --audio "stimuli/audio{run:02d}.wav" --montage biosemi128 --stored-unit uV \
  --output ../../datasets/ds004408/dataCND
```

`--audio` is only needed when `events.tsv` does not say which audio file was played
(the BIDS way is a `stim_file` column). It adds **Speech Envelope Vectors** and, when
there are `.TextGrid` files, **Word Onset Vectors (all words)** to `dataStim.mat` at
128 Hz, on the same scale and with the same trial lengths as the lab's CND
(see [docs/envelope.md](docs/envelope.md)).
`--envelope-method hilbert` (default) is the method of the CNSP datasets.

`--montage biosemi128` and `--stored-unit uV` make up for how ds004408 is stored (see
[Problems in datasets](#problems-in-datasets-not-in-the-converter)).

Other commands:

| Command | Use |
|---|---|
| `cnd-mne inspect <dataCND> --subject N` | Show what a CND file contains and check it |
| `cnd-mne verify-dataset <dataCND> --neural-unit uV` | Check every subject of a CND dataset |
| `cnd-mne compare-bids <original> <final> --subject …` | Compare an original BIDS dataset with the BIDS written after a round trip |

Each command has `--help`.

---

## Checking that a conversion is right

Do these three checks, from quickest to most thorough.

**1. Round trip: convert, convert back, compare.**
- CND → BIDS: `--verify` (above) does it in the same command. It must end with
  `"passed": true`.
- BIDS → CND → BIDS: convert with `from-bids`, write it back with `to-bids`, then

  ```bash
  uv run cnd-mne compare-bids /path/to/original_bids /path/to/final_bids \
    --subject 001 --task Oddball --final-subject 1 --event-column value
  ```

What "passed" means: same channels, sampling rate and number of samples; EEG values
equal within 1e-6 of each trial's maximum (BIDS stores EEG as 32-bit numbers, so tiny
rounding is expected); every event at the same time; stimulus features identical. The
report also lists what CND cannot hold (e.g. reference and ground electrode names).

**2. The official BIDS validator.** It checks that a folder follows the BIDS standard.
- **In the browser**, easiest: open <https://bids-standard.github.io/bids-validator/>
  and select the BIDS folder. The files stay on your computer.
- **In the terminal**: `deno run -ERWN jsr:@bids/validator ~/bids/LalorNatSpeech`
  (needs [Deno](https://deno.com)).

*Errors* must be fixed; *warnings* (e.g. "no README", "no participants age") are
normal. Our extra `_cnd.json` files are listed in `.bidsignore`, so the validator
skips them. They hold what BIDS has no place for (unit, trial order), so that
CND → BIDS → CND is exact. BIDS written by this tool passed bids-validator 1.15.

**3. Look at it.** Open the original and the converted dataset in the viewer
(Option 1) and check the channels, events and bad channels.

To check that converted data also gives the same **analysis** results, run
`CNSP/standardAnalysisScripts/CNSP2025_convertedDataAnalysis.m` with `refDatasetName`
set: it compares one converted subject with the same person in a CND made by the lab
(ds004408 sub-004 is LalorNatSpeech subject 10: same TRF, shape r = 0.996).

---

## Using the result in the CNSP scripts

`bids2cnd.py` puts the output in `CNSP/datasets/<name>/dataCND/`. Set
`datasetName = '<name>'` in `CNSP2025_convertedDataAnalysis.m` (or in
`CNSP2025_EEGpreprocessing.m` and `CNSP2025_forwardTRF_example1.m`).

For CND made from a BIDS dataset that this tool did not write:
- **Use `reRefType = 'Avg'`**: mastoid channels are only kept if the BIDS dataset
  types them as EOG/ECG/EMG.
- **Electrode positions** are only there if the BIDS dataset has `electrodes.tsv`,
  or if you give `--montage` (e.g. `biosemi128`).

---

## Problems in datasets, not in the converter

The converter copies the data exactly as the dataset stores them: round trips are
exact, and ds004408 sub-004, converted from OpenNeuro, gives the same TRF as the lab's
own CND of that person. So when a converted dataset looks wrong, the cause is almost
always how the BIDS dataset was stored. A well-structured BIDS dataset needs none of
the fixes below. The converter warns where it can, and each problem has a setting:

| Problem in the dataset | What you see | Fix (`bids2cnd.py` / command option) |
|---|---|---|
| Wrong unit declared (e.g. ds004408: microvolts labelled as volts) | Warning "EEG values above 1 V" | `storedUnit = "uV"` / `--stored-unit uV` |
| No `electrodes.tsv` | No electrode positions: no scalp maps, no bad-channel interpolation | `montage = "biosemi128"` (the cap used) / `--montage` |
| Audio not linked to the runs (no `stim_file` column in `events.tsv`) | No speech envelope | `audio = "stimuli/audio{run:02d}.wav"` / `--audio` |
| Channel types `n/a` | Error asking you to confirm they are EEG | `--treat-misc-as-eeg` |
| Mastoids typed as EEG, or missing | No `extChan`, so no mastoid reference | `reRefType = 'Avg'` in MATLAB |
| EEG and audio not aligned in time | No speech tracking (r ≈ 0) although the conversion is exact | None in the converter: check the dataset's README and `events.tsv` |
| Little data per participant (e.g. 2 runs) | Weak or no TRF for some participants | Download more runs (`runs = "all"`) |

Also handled automatically: participants who heard different stimuli or orders get
one `dataStim<N>.mat` each.

## Limits of the converter

- **EEG only.** MEG and fNIRS stop with an error.
- **One condition per task.** `condIdxs` is 1 for every trial; datasets with several
  conditions need a way to map them from `events.tsv` (not built yet).
- **Word onsets** from a TextGrid mark every word; the lab's CND marks content words
  only, so the feature is named "Word Onset Vectors (all words)".
- **The EEG keeps its original sampling rate** (CNSP preprocessing downsamples it).
- **CND → BIDS:** a CND file without a unit needs it given (`neuralUnit` /
  `--neural-unit`), as confirmed by the data owner; electrode positions in BIDS come
  from CND `chanlocs` and a scale (`coordinateScale` / `--coordinate-scale`), not from a
  measurement; empty trials cannot be stored as BIDS runs.

Datasets tested so far: [docs/datasets-tested.md](docs/datasets-tested.md).

---

## More documentation

- [docs/bids.md](docs/bids.md): how each CND field maps to BIDS, all checks
- [docs/gui.md](docs/gui.md): the viewer
- [docs/envelope.md](docs/envelope.md): speech envelope and word onsets
- [docs/field-mapping.md](docs/field-mapping.md): CND ↔ MNE in Python
- [README_developers.md](README_developers.md): Python API, tests, development

## Credits and licence

Based on `cnd-mne-converter` by Finn Clancy
([github.com/finnjclancy/cnd-mne-converter](https://github.com/finnjclancy/cnd-mne-converter)).
BIDS import/export, the viewer buttons and the speech envelope were added by Marco Curran
(MSc thesis, Trinity College Dublin, 2026; supervisor Giovanni M. Di Liberto).
Licence: see [LICENSE](LICENSE). Citation: [CITATION.cff](CITATION.cff).
