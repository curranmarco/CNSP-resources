# Speech envelope from BIDS audio

`cnd-mne from-bids` can add the speech envelope (and word onsets) to the CND
when a BIDS dataset includes its audio.

## Finding the audio for each run

1. **BIDS way:** `events.tsv` has a `stim_file` column naming a `.wav` in
   `stimuli/`; the row's `onset` is when it started.
2. **Otherwise:** `--audio` gives a pattern relative to the dataset folder,
   e.g. `"stimuli/audio{run:02d}.wav"` (run 1 → `audio01.wav`), for audio that
   starts with the recording (ds004408's README says so).

## What is added to `dataStim.mat`

Made to match the lab's own CND (LalorNatSpeech) as closely as possible:

- **Speech Envelope Vectors**, one track per trial, at `--stim-sfreq` (default
  128 Hz, as in CNSP). The audio is read on MATLAB's `audioread` scale (-1 to 1;
  16-bit samples divided by 32,768), so the values equal the lab's, not just
  the shape. Each trial ends where its audio ends, with MATLAB `resample`'s
  length (ceil), as in the lab's file.
- **Word Onset Vectors (all words)**, 1 at each word start, when a `.TextGrid`
  with a `words` tier sits next to the audio. The name says "all words" because
  the lab's "Word Onset Vectors" mark content words only (see below).
- Event-type features from `events.tsv`, at the same 128 Hz.
- `stimIdxs` (run numbers), `condIdxs` (all 1) and `condNames` (the task name),
  which the CNSP TRF scripts use to pick trials.

The EEG keeps its own rate; CND stores stimulus features at their own rate.

Checked on ds004408 runs 1-2 against LalorNatSpeech: same length (22,729 and
23,130 samples), same scale (ratio 1.0000), r = 0.9997.

## Envelope methods (`--envelope-method`)

| Method | What it does | Match with CNSP LalorNatSpeech envelope |
|---|---|---|
| `hilbert` (default) | magnitude of the Hilbert transform, resampled to 128 Hz with an anti-aliasing filter | r = 0.9997 |
| `mtrf` | Python port of mTRF-Toolbox `mTRFenvelope` (Lalor & Foxe 2010): mean power per window, square root, compression `log10(2)` | r = 0.90 |

The CNSP envelope was therefore made with the Hilbert method. CNSP's "Word
Onset Vectors" contain content words only (from separate text files); all of
them are in ours at the same sample (283/283 and 260/260). The words the lab
left out are function words (a, the, of, he, was, ...), contraction pieces
(s, t, ll, ve) and one name (salao).

## Check

```bash
uv run --extra bids python scripts/check_envelope.py \
  --bids "$R/open-datasets/ds004408" --subject 001 \
  --cnsp "$R/CNSP-resources/CNSP/datasets/LalorNatSpeech/dataCND" --cnsp-subject 10
```
