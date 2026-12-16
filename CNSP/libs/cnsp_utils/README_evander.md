# Evander's functions in cnsp_utils

Plotting and checking functions for CND data and CNSP TRF results, written by
Evander for the CNSP initiative. They work with the standard CNSP analysis
scripts in `../../standardAnalysisScripts/`, which already add both folders to the
MATLAB path (`cnsp_utils` and `cnsp_utils/cnd`).

| Function | Folder | What it does |
|---|---|---|
| `cndtopoplot` | `cnd/` | Interactive scalp map (wraps EEGLAB's `topoplot`): hover to see channel names, slider/scroll for several maps |
| `cndtopoplotScenarios` | `cnd/` | Ready-made scalp maps of your data and TRF results, one command each |
| `cndCheck` | `cnd/` | Checks that `dataStim.mat` / `dataSubX.mat` follow the CND format |
| `mTRF_plotTRFWeightsSEM` | `cnsp_utils/` | TRF waveforms averaged over subjects, with SEM shading |
| `mTRF_plotTRFPeaks` | `cnsp_utils/` | Finds the TRF peaks and troughs; click on the TRF to see the scalp map at that time |

Names follow the rest of `cnsp_utils`: functions that work on CND structures start
with `cnd`, plots of mTRF models start with `mTRF_plot`. Old names:
`plotTRFweightsSEM` → `mTRF_plotTRFWeightsSEM`, `cnsp_plotTRFPeaks` → `mTRF_plotTRFPeaks`.

## Quick start: no code needed

1. Run `CNSP2025_forwardTRF_example1.m` as usual. It saves
   `resultFigures/<band>/TRF_nSub*_condIdx*_stimIdx*.mat`.
2. Open `standardAnalysisScripts/CNSP2025_resultScenarios.m` and run it section by
   section (Ctrl/Cmd+Enter in each `%%` block). It finds your results and makes
   every figure below with no edits.

To change a figure, copy its one-line call from that script into your own and edit
the options.

The scripts for datasets converted from BIDS (`CNSP2025_convertedDataExample.m` and
`CNSP2025_convertedDataAnalysis.m`) use all five functions too: the checks before the
analysis and the result figures after it (see
`standardAnalysisScripts/convertedAnalysis_utils/README.md`).

## The functions

### cndtopoplot

```matlab
cndtopoplot(data, chanlocs, 'Name', value, ...)
```

`data` is one map `[1 x channels]` or several `[maps x channels]` (a slider appears);
`[]` shows the electrode layout only. `chanlocs` is the EEGLAB channel structure
(e.g. `eeg.chanlocs` in a CND file).

| Option | Meaning |
|---|---|
| `'title'`, `'legend'` | Figure title, colour-bar label |
| `'labels'` | `'off'` (dots), `'on'` (names), `'both'`, `'numbers'` |
| `'hover'` | `'on'`/`'off'`: channel name when hovering (single map only) |
| `'frameName'`, `'frameLabels'` | Slider text, e.g. `'Subject'`, or one label per map: `{'100 ms','200 ms'}` |
| `'clim'` | Fixed colour limits `[min max]`, kept when moving the slider |

```matlab
cndtopoplot(mean(rAllElec,2)', chanlocs, 'title', 'Prediction r', 'legend', 'r');
cndtopoplot(rAllElec', chanlocs, 'frameName', 'Subject', 'clim', [-0.1 0.1]);
cndtopoplot([], chanlocs, 'labels', 'on', 'title', 'Electrode layout');
```

### cndtopoplotScenarios

```matlab
cndtopoplotScenarios(scenario, 'Name', value, ...)
```

| Scenario | Shows |
|---|---|
| `'layout'` | Electrode positions with labels (check the cap) |
| `'meanR'` | Group-average prediction correlation per electrode |
| `'subjectR'` | The same per subject (slider), on one colour scale |
| `'trfLatencies'` | TRF weights at fixed latencies (default 0, 50, 100, 150, 200, 300 ms) |
| `'trfPeaks'` | TRF weights at the peaks of the TRF Global Field Power |
| `'compareR'` | Two results files (e.g. envelope vs word onset) and their difference |
| `'channelStd'` | Data quality from the CND files, before any TRF: flags noisy or flat electrodes |
| `'all'` | Every scenario the available files allow |

Options: `'resultsFile'`, `'compareFile'`, `'dataFolder'`, `'latencies'`, `'feature'`,
`'nPeaks'`, `'peakWindow'`. See `help cndtopoplotScenarios`.

```matlab
cndtopoplotScenarios('trfLatencies', 'latencies', [50 100 200])
cndtopoplotScenarios('channelStd', 'dataFolder', '../datasets/LalorNatSpeech/dataCND/')
```

### mTRF_plotTRFWeightsSEM

```matlab
mTRF_plotTRFWeightsSEM(modelAll, chanlocs, semFlag, channels, plotNormFlag, fontSize)
```

`semFlag`: 0 = mean only, 1 = mean ± SEM shading, 2 = density line. `channels`: cell
array of labels (empty = all). `plotNormFlag`: normalise each subject's TRF first
(default 1, as in `mTRFmodelAvg`).

```matlab
mTRF_plotTRFWeightsSEM(modelAll, chanlocs, 1, {'A1','C21'}, 1, 14);
```

### mTRF_plotTRFPeaks

```matlab
peaks = mTRF_plotTRFPeaks(modelAll, chanlocs, 'channels', {'A1','C21'}, 'nPeaks', 3, 'nTroughs', 2);
```

Returns the latencies and amplitudes of the peaks and troughs, and opens a figure
where clicking on the TRF shows the scalp map at that time. Options: `'channels'`,
`'dim2plot'`, `'timeRange'`, `'nPeaks'`, `'nTroughs'`, `'displayTopoplot'` (false =
numbers only), `'figTitle'`.

`'channels'` chooses the electrodes whose average TRF is drawn and searched for peaks
(labels or indices; default: all). With average reference the mean over all electrodes
is zero at every latency, so the peaks would mean nothing: pass a few electrodes (e.g.
the best-predicted ones). The function warns when this happens.

### cndCheck

```matlab
[summary, results, passed] = cndCheck('dataStim.mat', 'dataSub1.mat', 1);
[summary, results, passed] = cndCheck([], 'dataSub1.mat', 0);   % neural file only
```

Checks structure, required fields, data format and that stimulus and neural files
agree (number of trials, lengths). `verbose = 1` prints every check.

## Known limits

- `cndCheck` needs MATLAB (it uses `table`). It checks NaN/Inf only in the first few
  trials (`options.maxSamples`, default 5).
- `cndCheck` and the converter's validator (`../../cnd_bids_converter`) disagree on one
  rule: whether stimulus and EEG may have different sampling rates. The CND
  specification should settle this.
- Needs EEGLAB's `topoplot` on the path: the CNSP scripts add it.

## Credits

Functions by Evander. `cndplottopo` was renamed `cndtopoplot`, and its
`'clim'`/`'frameLabels'` options and the scenarios were added during Marco Curran's
MSc thesis (Trinity College Dublin, 2026), supervised by Giovanni M. Di Liberto.
