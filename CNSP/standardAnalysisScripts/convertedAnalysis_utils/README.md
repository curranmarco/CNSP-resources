# Analysis check on CND converted from BIDS

`../CNSP2025_convertedDataAnalysis.m` runs the standard CNSP analysis on CND files made by
`cnd-mne-converter` and compares them with the lab's own CND.

## How to run

1. In MATLAB, go to `CNSP/standardAnalysisScripts`.
2. Open `CNSP2025_convertedDataAnalysis.m` and run it section by section (Cmd+Enter on Mac).
3. Figures appear on screen and are saved (PNG + FIG) in
   `resultFigures/1-8Hz/convertedCheck/`. The full run takes a few minutes; most of it is
   preprocessing three datasets.

Datasets it expects in `CNSP/datasets/`:

| Folder | What it is | How it was made |
|---|---|---|
| `LalorNatSpeech` | the lab's CND, subject 10 | CNSP |
| `LalorNatSpeech_roundtrip` | the same subject after CND → BIDS → CND | `cnd-mne to-bids`, then `cnd-mne from-bids repos/demo/cnd_to_bids --subject 10 --task natspeech` |
| `ds004408_converted` | OpenNeuro ds004408 sub-001, runs 1–2, BIDS → CND, envelope from the audio | `cnd-mne from-bids ds004408 --subject 001 --task listening --audio "stimuli/audio{run:02d}.wav"` |

## What each section shows

| Section | Figure | Question it answers |
|---|---|---|
| A1–A2 | `A_speechEnvelope` | Is our envelope (from the BIDS audio) the same as the one in the lab's CND? |
| B1 | (none) | CNSP preprocessing, 1–8 Hz, same code for all three datasets |
| B2–B3 | `B_TRF_*` | The standard CNSP figure (`mTRF_plotForwardTRF`) for each dataset |
| B4 | `B_compare_*` | Lab vs converted, side by side: GFP, TRF at A1/C21, prediction-r and TRF scalp maps |
| B5 | interactive | All prediction-r maps in `cndtopoplot`, one per slider position |

## Same as the CNSP scripts

The functions in this folder are `CNSP2025_EEGpreprocessing.m` and
`CNSP2025_forwardTRF_example1.m` moved into functions, so several datasets run in one go:
same filters, 64 Hz, 1–8 Hz, bad-channel interpolation, average reference, lags −100 to
600 ms, the same λ grid, `mTRFcrossval` then `mTRFtrain`.

Differences, each printed when it happens:
- **Average reference only.** The converted ds004408 CND has no mastoid channels.
- **Trial selection.** ds004408 has runs 1–2 on this laptop, so the lab subject is also
  run on trials 1–2 for that comparison.
- **No `condIdxs` in a CND from generic BIDS.** All trials are treated as condition 1.
  (Converter gap: `from-bids` should write `condIdxs`/`stimIdxs`.)
- **Missing electrode positions** (no `electrodes.tsv` in ds004408) are copied from
  `chanlocs128.mat` by label (same BioSemi 128 cap).
- **Filters.** Without MATLAB's DSP System Toolbox (`fdesign`), the same 4th-order
  Butterworth is built with `butter`/`filtfilt`.
- **Normalised TRF weights** in the comparison (as `mTRFmodelAvg(...,1)` does), because
  the datasets are stored in different units.
