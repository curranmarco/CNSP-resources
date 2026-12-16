# Analysis of datasets converted from BIDS

Two scripts in `standardAnalysisScripts/`, both run from that folder:

| Script | Use it to |
|---|---|
| `CNSP2025_convertedDataExample.m` | See what the analysis gives. Nothing to change: it runs on the example subject in the repository (`../datasets/ds004408/`, OpenNeuro ds004408 sub-004), with every check and figure, and compares it with the same person in the lab's LalorNatSpeech CND if that dataset is on the computer. |
| `CNSP2025_convertedDataAnalysis.m` | Analyse your own converted dataset. Set `datasetName` (and `subjects`, if not all) at the top and run. |

Both do the same steps:

1. **Check the converted files**: `cndCheck`, the electrode layout (`cndtopoplot`) and a
   data-quality map of every electrode (`cndtopoplotScenarios('channelStd')`).
2. **Preprocessing**: the steps of `CNSP2025_EEGpreprocessing.m`.
3. **Forward TRF**: the steps of `CNSP2025_forwardTRF_example1.m`, and its standard figure.
4. **Result figures** with Evander's functions (`cndResultFigures`): prediction r on the
   scalp (mean and per subject), the TRF on the scalp at its peaks, the TRF at the best
   electrodes with SEM across subjects, and the interactive TRF-peak viewer.
5. **Comparison with the lab's CND** of the same person (optional; `cndCompareWithLab`):
   speech envelope, forward TRF side by side, and the two prediction-r maps in
   `cndtopoplot`.

Results go to `resultFigures/<band>/<datasetName>/` (the example: `example_ds004408/`):
the results file in the same format as `CNSP2025_forwardTRF_example1.m`, and PNGs of the
figures that are not interactive. Slider and click figures stay on screen only.

## The helpers in this folder

| Function | What it does |
|---|---|
| `cndPreprocess` | One subject through the steps of `CNSP2025_EEGpreprocessing.m` |
| `cndForwardTRF` | One subject through the steps of `CNSP2025_forwardTRF_example1.m` |
| `cndResultFigures` | Evander's result figures, one line each: edit a figure here |
| `cndCompareWithLab` | Converted subject vs the same person in a lab CND |
| `cndFindFeature` | Index of a stimulus feature by name (e.g. `'envelope'`) |
| `mTRF_plotTRFComparison` | Lab vs converted TRF, side by side (GFP, TRF, scalp maps) |
| `zeroPhaseFilter` | The CNSP filters, with a fallback when the DSP System Toolbox is missing |
| `pearsonR`, `figTitle` | Correlation without the Statistics Toolbox; a title across a figure |

Evander's functions themselves are in `../../libs/cnsp_utils` (see `README_evander.md` there).
