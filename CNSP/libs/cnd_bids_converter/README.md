# cnd_bids_converter

Convert brain recordings between **CND** (the format the CNSP analysis scripts use)
and **BIDS** (the community standard, e.g. OpenNeuro), through MNE-Python.

- **CND → BIDS**: share a CNSP dataset in the standard format.
- **BIDS → CND**: analyse any BIDS EEG dataset with the CNSP scripts.
- **Speech envelope**: if the BIDS dataset has the audio, compute the envelope the
  CNSP way and add it to `dataStim.mat`.

Two ways to use it:
1. **The MNE viewer**: open a dataset, look at it, click *Save as CND* or *Save as BIDS*.
   No commands to learn.
2. **The terminal**: one command per conversion, for many subjects or scripts.

EEG only (MEG and fNIRS are not supported yet).

---

## Install (once)

You need Python 3.10+ and [uv](https://docs.astral.sh/uv/), which installs everything
else.

```bash
# macOS:   brew install uv
# others:  see https://docs.astral.sh/uv/getting-started/installation/

cd CNSP/libs/cnd_bids_converter
uv sync --locked --extra bids --extra gui
uv run cnd-mne --help          # should list: gui, browse, inspect, verify-dataset, to-bids, from-bids, compare-bids
```

Run every command below from this folder (`CNSP/libs/cnd_bids_converter`).

---

## Option 1: the MNE viewer (simplest)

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

## Option 2: the terminal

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

Two options fix common problems in other people's datasets:
- `--montage biosemi128`: electrode positions from an MNE standard cap when the dataset
  has no `electrodes.tsv` (every channel name must be on that cap).
- `--stored-unit uV`: the real unit of the values when the dataset declares the wrong
  one. The converter warns when EEG values are above 1 V, which means exactly this.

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

To check that the converted data also gives the same **analysis** results, use
`CNSP/standardAnalysisScripts/CNSP2025_convertedDataAnalysis.m`. It runs the CNSP
preprocessing and forward TRF on the lab's CND and on converted CND, and plots them
side by side.

---

## Using the result in the CNSP scripts

Put the output in `CNSP/datasets/<name>/dataCND/` and set `datasetName = '<name>'`
in `CNSP2025_EEGpreprocessing.m` and `CNSP2025_forwardTRF_example1.m`.

For CND made from a BIDS dataset that this tool did not write:
- **Use `reRefType = 'Avg'`**: mastoid channels are only kept if the BIDS dataset
  types them as EOG/ECG/EMG.
- **Electrode positions** are only there if the BIDS dataset has `electrodes.tsv`,
  or if you give `--montage` (e.g. `biosemi128`).

---

## Known limits

- **EEG only.** MEG and fNIRS stop with an error.
- **Units.** If a CND file does not say its unit, you must give it (`--neural-unit`),
  as confirmed by the data owner.
- **Electrode positions** in BIDS come from CND `chanlocs` and a scale assumption
  (`--coordinate-scale`), not from a measurement.
- **Empty trials** cannot be stored as BIDS runs.
- **Event features** from someone else's BIDS are impulse tracks named after the raw
  event codes; a continuous feature such as the envelope needs the audio.
- **Word onsets** from a TextGrid mark every word; the lab's CND marks content words
  only, so the feature is named "Word Onset Vectors (all words)".
- **Mastoids:** a BIDS dataset without EOG/ECG/EMG-typed mastoid channels gives a CND
  without `extChan`, so use `reRefType = 'Avg'`.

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
