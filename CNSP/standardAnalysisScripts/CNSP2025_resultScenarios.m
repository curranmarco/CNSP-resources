% Cognition and Natural Sensory Processing (CNSP) open-science initiative
% Ready-made figures ("fixed scenarios") for CND data and TRF results
%
% Run this script from the standardAnalysisScripts folder AFTER
% CNSP2025_forwardTRF_example1.m. With the default settings it needs no
% changes: it finds the newest results file in ./resultFigures/ and plots
% it in several standard ways. Run it section by section (Ctrl/Cmd+Enter
% in each %% block) to see one figure type at a time.
%
% Each figure is produced by one short call. Once you want to change
% something, copy that call into your own script and edit its options
% (type "help cndtopoplot" or "help cndtopoplotScenarios" for the list).
%
% Functions used (Evander's, in ../libs/cnsp_utils/):
%   cnd/cndtopoplot, cnd/cndtopoplotScenarios - scalp maps (topoplots)
%   cnd/cndCheck                              - CND format checks
%   mTRF_plotTRFWeightsSEM                    - TRF waveforms with SEM shading
%   mTRF_plotTRFPeaks                         - TRF peaks + click-to-see scalp map
% Authors: Evander (functions), CNSP initiative
% Version 0.1 - 26/10/2026

clear
close all

% Paths (written with fullfile so they work on Windows, macOS and Linux)
libs = fullfile('..', 'libs');
addpath(fullfile(libs, 'cnsp_utils'));
addpath(fullfile(libs, 'cnsp_utils', 'cnd'));
addpath(fullfile(libs, 'mTRF-Toolbox_v2', 'mtrf'));
addpath(genpath(fullfile(libs, 'eeglab', 'functions')));

% Parameters - the same as in CNSP2025_forwardTRF_example1.m
datasetName = 'LalorNatSpeech';
freqBandName = '1-8Hz';
stimIdx = 1;          % 1: envelope; 2: word onset (dataset specific)
condIdx = 1;

dataFolder = fullfile('..', 'datasets', datasetName, 'dataCND');
resultFiles = dir(fullfile('resultFigures', freqBandName, ...
    sprintf('TRF_nSub*_condIdx%d_stimIdx%d.mat', condIdx, stimIdx)));
if isempty(resultFiles)
    error('No results found. Run CNSP2025_forwardTRF_example1.m first.');
end
resultsFile = fullfile(resultFiles(1).folder, resultFiles(1).name);
load(resultsFile, 'modelAll', 'rAllElec', 'chanlocs');
fprintf('Loaded %s (%d subjects, %d channels)\n', resultFiles(1).name, ...
    size(rAllElec, 2), size(rAllElec, 1));

%% PART A - Scalp maps with cndtopoplot

%% A1. Electrode layout: check the cap before looking at results
cndtopoplotScenarios('layout', 'resultsFile', resultsFile);

%% A2. Where the TRF predicts the EEG best (average across subjects)
cndtopoplotScenarios('meanR', 'resultsFile', resultsFile);

%% A3. The same map for each subject (use the slider or mouse scroll)
cndtopoplotScenarios('subjectR', 'resultsFile', resultsFile);

%% A4. TRF weights at fixed time-latencies (slider moves through latencies)
cndtopoplotScenarios('trfLatencies', 'resultsFile', resultsFile, ...
    'latencies', [0 50 100 150 200 300]);

%% A5. TRF weights at the main peaks of the TRF (Global Field Power)
cndtopoplotScenarios('trfPeaks', 'resultsFile', resultsFile, 'nPeaks', 3);

%% A6. Compare two analyses, e.g., envelope (stimIdx 1) vs word onset (stimIdx 2)
% Needs a second run of the forward TRF script with stimIdx = 2.
compareFiles = dir(fullfile('resultFigures', freqBandName, ...
    sprintf('TRF_nSub*_condIdx%d_stimIdx2.mat', condIdx)));
if stimIdx ~= 2 && ~isempty(compareFiles)
    cndtopoplotScenarios('compareR', 'resultsFile', resultsFile, ...
        'compareFile', fullfile(compareFiles(1).folder, compareFiles(1).name));
else
    disp('A6 skipped: no stimIdx2 results file to compare with');
end

%% A7. Data quality of the CND recordings (no TRF needed)
% Loads every dataSub*.mat, so it can take a minute on large datasets.
cndtopoplotScenarios('channelStd', 'dataFolder', dataFolder);

%% PART B - Other ready-made figures

%% B1. TRF waveforms with SEM shading at the 3 best-predicted electrodes
[~, order] = sort(mean(rAllElec, 2), 'descend');
bestChannels = {chanlocs(order(1:3)).labels};
figure('Color', 'w', 'Name', 'TRF with SEM');
mTRF_plotTRFWeightsSEM(modelAll, chanlocs, 1, bestChannels, 1, 14);

%% B2. TRF peaks: click anywhere on the TRF line to see its scalp map
% Note: peaks are found on the average of the 3 best-predicted electrodes of
% B1 (the average over ALL electrodes is zero with average reference);
% compare them with the GFP peaks of A5.
peaks = mTRF_plotTRFPeaks(modelAll, chanlocs, 'channels', bestChannels, 'nPeaks', 3, 'nTroughs', 2, ...
    'timeRange', [-100 600], 'figTitle', 'TRF peaks');

%% B3. Check that the dataset follows the CND format (one subject)
% Note: stimulus and EEG may legitimately have different sampling rates in
% CND, which cndCheck currently reports as a failure.
subFiles = dir(fullfile(dataFolder, 'dataSub*.mat'));
if ~isempty(subFiles)
    [summary, checkResults, passed] = cndCheck(fullfile(dataFolder, 'dataStim.mat'), ...
        fullfile(dataFolder, subFiles(1).name), 1);
end
