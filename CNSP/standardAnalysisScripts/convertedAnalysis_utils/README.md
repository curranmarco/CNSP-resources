# Helpers for CNSP2025_convertedDataAnalysis.m

`../CNSP2025_convertedDataAnalysis.m` runs the CNSP preprocessing and forward TRF on a
dataset converted from BIDS with `../../libs/cnd_bids_converter/bids2cnd.py`, and can
compare one subject with the same person in a CND made by the lab.

## How to run

1. In MATLAB, go to `CNSP/standardAnalysisScripts`.
2. Open `CNSP2025_convertedDataAnalysis.m`, set `datasetName` (default: the example
   dataset `ds004408`) and run it, or run it section by section (Ctrl/Cmd+Enter).
3. Results and figures are saved in `resultFigures/<band>/<datasetName>/`. The results
   file has the same format as `CNSP2025_forwardTRF_example1.m`, so
   `CNSP2025_resultScenarios.m` can plot it too.

To compare with the lab's data, set `refDatasetName = 'LalorNatSpeech'` (needs the lab's
`dataSub10.mat` in `CNSP/datasets/LalorNatSpeech/dataCND/`). ds004408 sub-004 is the
same person as LalorNatSpeech subject 10.

## The helpers

| Function | What it does |
|---|---|
| `cndPreprocess` | One subject through the steps of `CNSP2025_EEGpreprocessing.m` |
| `cndForwardTRF` | One subject through the steps of `CNSP2025_forwardTRF_example1.m` |
| `cndFindFeature` | Index of a stimulus feature by name (e.g. `'envelope'`) |
| `mTRF_plotTRFComparison` | Lab vs converted TRF, side by side (GFP, TRF, scalp maps) |
| `zeroPhaseFilter` | The CNSP filters, with a fallback when the DSP System Toolbox is missing |
| `pearsonR`, `figTitle` | Correlation without the Statistics Toolbox; a title across a figure |
