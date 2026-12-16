OpenNeuro ds004408: EEG responses to continuous naturalistic speech.
Example dataset converted from BIDS to CND (one subject).

What is here
  dataCND/dataSub4.mat   sub-004, runs 1-2 (128-channel BioSemi EEG, 512 Hz, microvolts,
                         standard BioSemi electrode positions)
  dataCND/dataStim.mat   Speech Envelope Vectors and Word Onset Vectors (all words) for
                         audiobook segments 1-2, at 128 Hz, computed from the dataset's audio

  sub-004 is the same participant as subject 10 of the LalorNatSpeech dataset, so the two
  can be compared directly (CNSP2025_convertedDataAnalysis.m, refDatasetName).

How it was made
  CNSP/libs/cnd_bids_converter/bids2cnd.py with its default settings:
    subjects = ["004"], task = "listening", runs = [1, 2],
    audio = "stimuli/audio{run:02d}.wav", montage = "biosemi128", storedUnit = "uV"
  The last three settings make up for how this dataset is stored: no stim_file column in
  events.tsv, no electrodes.tsv, and EEG values in microvolts labelled as volts.

Adding more subjects or runs
  In bids2cnd.py set, e.g., subjects = ["001", "002", "003"] (or "all") and runs = "all",
  then run from CNSP/libs/cnd_bids_converter:
    uv run --extra bids --extra download python bids2cnd.py
  It downloads the BIDS files from OpenNeuro into ds004408/bids/ and adds the subjects here.
  The analysis: CNSP/standardAnalysisScripts/CNSP2025_convertedDataExample.m (this example,
  nothing to change) and CNSP2025_convertedDataAnalysis.m (any converted dataset).

Source and licence
  https://openneuro.org/datasets/ds004408 (doi:10.18112/openneuro.ds004408.v1.0.8), CC0.
  Authors: Giovanni M Di Liberto, Michael P Broderick, Ole Bialas, Edmund C Lalor.

Please cite:
  Di Liberto, G. M., O'Sullivan, J. A., & Lalor, E. C. (2015). Low-frequency cortical
  entrainment to speech reflects phoneme-level processing. Current Biology, 25(19), 2457-2465.
  Broderick, M. P., Anderson, A. J., Di Liberto, G. M., Crosse, M. J., & Lalor, E. C. (2018).
  Electrophysiological correlates of semantic dissimilarity reflect the comprehension of
  natural, narrative speech. Current Biology, 28(5), 803-809.
