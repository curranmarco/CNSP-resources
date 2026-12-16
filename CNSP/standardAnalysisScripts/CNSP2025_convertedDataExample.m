% Cognition and Natural Sensory Processing (CNSP) open-science initiative
% Example: a dataset converted from BIDS, analysed the CNSP way
%
% Nothing to change: this script runs on the example subject included in
% the repository, ../datasets/ds004408/ (OpenNeuro ds004408, sub-004,
% runs 1-2, converted with ../libs/cnd_bids_converter/bids2cnd.py). It
% goes through every step and every figure, so you can see what the
% analysis gives before using it on your own data:
%   1. check the converted files
%   2. preprocessing           (as CNSP2025_EEGpreprocessing.m)
%   3. forward TRF             (as CNSP2025_forwardTRF_example1.m)
%   4. result figures          (Evander's functions)
%   5. comparison with the lab's own CND of the same person (sub-004 is
%      subject 10 of LalorNatSpeech), if that dataset is on this computer
%
% With one subject, the figures that compare subjects show a single one;
% the comments say what they show with a full dataset. For your own
% dataset, use CNSP2025_convertedDataAnalysis.m (same steps, with settings).
% Run it section by section (Ctrl/Cmd+Enter) to look at each step.
%
% Author: Marco Curran (MSc thesis, Trinity College Dublin), based on the
%         CNSP2025 standard analysis scripts by Giovanni M. Di Liberto
% Last update: 16 December 2026

clear
close all
addpath ../libs/cnsp_utils
addpath ../libs/cnsp_utils/cnd
addpath ../libs/mTRF-Toolbox_v2/mtrf
addpath ../libs/NoiseTools
addpath ../libs/eeglab
addpath convertedAnalysis_utils
eeglab
close

% Settings of the example (the same as the CNSP standard scripts)
datasetName = 'ds004408';
subjectFile = 'dataSub4.mat';
reRefType = 'Avg';        % ds004408 has no mastoid channels
freqBand = 5;             % 1-8 Hz
downFs = 64;              % Hz
opt.tmin = -100;
opt.tmax = 600;
opt.lambdas = [1e-4,1e-3,1e-2,1e-1,1e0,1e1,1e2,1e3,1e4];
opt.stimIdx = 1;          % 1: speech envelope
opt.condIdx = 1;
opt.reRefType = reRefType;
opt.downFs = downFs;
opt.trials = [];

[freqBandName,~] = getFreqParams(freqBand);
cndFolder = ['../datasets/',datasetName,'/dataCND/'];
resultFolder = ['resultFigures/',freqBandName,'/example_',datasetName,'/'];
if ~exist(resultFolder,'dir'), mkdir(resultFolder); end

%% 1. The converted files
% cndCheck (Evander): do the files follow the CND format?
[~,~,stimOK] = cndCheck([cndFolder,'dataStim.mat'],[],0);
[~,~,eegOK]  = cndCheck([],[cndFolder,subjectFile],0);
fprintf('cndCheck: dataStim.mat passed = %d | %s passed = %d\n', stimOK, subjectFile, eegOK);

% What bids2cnd.py wrote: 128-channel EEG in microvolts, and the speech
% envelope and word onsets computed from the dataset's audio
load([cndFolder,'dataStim.mat'],'stim')
raw = load([cndFolder,subjectFile],'eeg');
fprintf('EEG: %d trials, %d channels, %g Hz, unit %s | stimulus: %s at %g Hz\n', ...
    length(raw.eeg.data), size(raw.eeg.data{1},2), raw.eeg.fs, raw.eeg.dataUnit, ...
    strjoin(stim.names,', '), stim.fs);

% Electrode layout (Evander's cndtopoplot). ds004408 has no electrode
% file, so bids2cnd.py took the positions of the standard BioSemi 128 cap
cndtopoplot([], raw.eeg.chanlocs, 'labels', 'on', 'hover', 'off', ...
    'title', 'Electrode layout - ds004408 (standard BioSemi 128 cap)');
print(gcf,[resultFolder,'check_electrodeLayout.png'],'-dpng','-r150');
clear raw

% Data quality before any analysis (Evander's cndtopoplotScenarios): each
% electrode's SD relative to the median electrode. Noisy electrodes go
% towards 3, flat ones towards 0, and are listed in the Command Window.
% With a full dataset: one map per subject, with a slider.
cndtopoplotScenarios('channelStd', 'dataFolder', cndFolder);

%% 2. Preprocessing (same steps as CNSP2025_EEGpreprocessing.m)
% Low-pass 8 Hz, downsample to 64 Hz, high-pass 1 Hz, bad-channel interpolation
preFile = [cndFolder,freqBandName,'/pre_',subjectFile];
if ~exist(preFile,'file')
    eeg = importdata([cndFolder,subjectFile]);
    eeg = cndPreprocess(eeg,freqBand,downFs);
    if ~exist([cndFolder,freqBandName],'dir'), mkdir([cndFolder,freqBandName]); end
    save(preFile,'eeg')
end

%% 3. Forward TRF (same steps as CNSP2025_forwardTRF_example1.m)
% Envelope -> EEG model, lambda chosen by cross-validation over the trials,
% then the lab's standard figure
load(preFile,'eeg')
res = cndForwardTRF(eeg,stim,opt);
modelAll = res.model;
rAll = res.rAll;
rAllElec = res.rAllElec;
chanlocs = res.eeg.chanlocs;
figure('Name','Forward TRF - example','Color','w');
mTRF_plotForwardTRF(res.eeg,modelAll,rAllElec);
resultsFile = [resultFolder,'TRF_nSub1_condIdx1_stimIdx1'];
save([resultsFile,'.mat'],'modelAll','rAll','rAllElec','chanlocs')
print(gcf,[resultsFile,'.png'],'-dpng','-r150');
fprintf('Prediction correlation r = %.4f (best lambda = %g)\n', rAll, res.bestLambda);

%% 4. Result figures (Evander's functions)
% 1. Prediction r on the scalp: where the envelope predicts the EEG best
%    (with a full dataset: the mean over subjects)
% 2. Prediction r per subject: one subject here; with a full dataset, a
%    slider to go through every subject on one colour scale
% 3. TRF on the scalp at its 3 strongest peaks (slider): the classic
%    fronto-central pattern of the auditory response
% 4. TRF at the 3 best electrodes: one line here; with a full dataset, the
%    mean with SEM shading across subjects
% 5. TRF peaks and troughs at the same 3 electrodes: click anywhere on the
%    TRF to see the scalp map at that time
% Each figure is one line in convertedAnalysis_utils/cndResultFigures.m.
cndResultFigures([resultsFile,'.mat'], resultFolder);

%% 5. The same person in the lab's own CND
% ds004408 sub-004 is subject 10 of the lab's LalorNatSpeech dataset. If
% that dataset is in ../datasets/LalorNatSpeech/dataCND/, this compares
% the envelope, the TRF and the prediction-r maps: converted from BIDS,
% the same person gives the same result as the lab's own file.
refFolder = '../datasets/LalorNatSpeech/dataCND/';
if exist([refFolder,'dataSub10.mat'],'file')
    conv = struct('name',datasetName, 'file',subjectFile, ...
        'stimFile',[cndFolder,'dataStim.mat'], 'res',res);
    ref = struct('name','LalorNatSpeech', 'folder',refFolder, 'subject',10);
    cndCompareWithLab(conv, ref, opt, freqBand, resultFolder);
else
    disp('LalorNatSpeech subject 10 not found in ../datasets/LalorNatSpeech/dataCND/: comparison skipped.')
end
fprintf('Figures saved in %s\n', resultFolder);
