% Cognition and Natural Sensory Processing (CNSP) open-science initiative
% Forward TRF on a dataset converted from BIDS
%
% This script runs the CNSP preprocessing and forward-TRF analysis (the
% same steps and settings as CNSP2025_EEGpreprocessing.m and
% CNSP2025_forwardTRF_example1.m) on a dataset converted from BIDS with
% ../libs/cnd_bids_converter/bids2cnd.py, and makes the ready-made result
% figures of Evander's functions (cndtopoplot, cndtopoplotScenarios,
% mTRF_plotTRFWeightsSEM, mTRF_plotTRFPeaks, cndCheck). Optionally, it also
% compares one converted subject with the same person in a CND made by the lab.
%
% To analyse a dataset:
%   1. convert it with bids2cnd.py (see ../libs/cnd_bids_converter/README.md);
%   2. set datasetName below to the same name (and subjects, if not all);
%   3. run this script (or section by section, Ctrl/Cmd+Enter).
%
% To first see what the analysis gives, without changing anything, run
% CNSP2025_convertedDataExample.m (one example subject in the repository).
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

% Parameters - dataset converted from BIDS
datasetName = 'ds004408'; % this is the name of the dataset folder (which must be inside ../datasets/)
reRefType = 'Avg';        % 'Avg', or 'Mastoids' if the dataset has mastoid channels (eeg.extChan)
freqBand = 5;             % 1: delta, 2: theta, 3: alpha, 4: beta, 5: 1-8Hz; 6: broadband
                          % see getFreqParams function
stimIdx = 1;              % feature index; 1: speech envelope (when converted with audio)
condIdx = 1;              % condition index (converted datasets have one condition)
subjects = [];            % [] = all subjects in the dataset, or e.g. [1 3 5] (as in dataSub<N>.mat)

% Optional - compare one subject with the same person in a CND made by the
% lab. Leave refDatasetName empty ('') to skip. Example: ds004408 sub-004
% is subject 10 of the lab's LalorNatSpeech dataset.
refDatasetName = '';      % e.g. 'LalorNatSpeech'
refSubject = 10;          % subject number in the lab's dataset
convSubject = 4;          % the same person in the converted dataset

% Fixed parameters (the same as in the CNSP standard scripts)
downFs = 64; % Hz
dataMainFolder = '../datasets/';
dataCNDSubfolder = '/dataCND/';
redoPreprocessing = false; % true: preprocess again even if pre_dataSub*.mat exists
eegFilenames = dir([dataMainFolder,datasetName,dataCNDSubfolder,'dataSub*.mat']);
if ~isempty(subjects)
    subNums = cellfun(@(f) str2double(regexprep(f,'\D','')), {eegFilenames.name});
    eegFilenames = eegFilenames(ismember(subNums, subjects));
end
nSubs = length(eegFilenames);
if nSubs == 0
    error('No dataSub*.mat in %s (or none of the chosen subjects). Convert the dataset first with bids2cnd.py.', ...
        [dataMainFolder,datasetName,dataCNDSubfolder]);
end

% TRF hyperparameters (as in CNSP2025_forwardTRF_example1.m)
opt.tmin = -100;
opt.tmax = 600;
opt.lambdas = [1e-4,1e-3,1e-2,1e-1,1e0,1e1,1e2,1e3,1e4];
opt.stimIdx = stimIdx;
opt.condIdx = condIdx;
opt.reRefType = reRefType;
opt.downFs = downFs;
opt.trials = [];          % [] = all trials

[freqBandName,~] = getFreqParams(freqBand);
cndFolder = [dataMainFolder,datasetName,dataCNDSubfolder];
resultFolder = ['resultFigures/',freqBandName,'/',datasetName,'/'];
if ~exist(resultFolder,'dir'), mkdir(resultFolder); end

% One dataStim.mat for all subjects, or one dataStim<N>.mat per subject
% (when subjects heard different stimuli or orders)
subNumber = @(name) regexprep(name,'\D','');
sameStim = exist([cndFolder,'dataStim.mat'],'file') > 0;
stimFileOf = @(name) [cndFolder,'dataStim',repmat(subNumber(name),1,~sameStim),'.mat'];

%% 1. Check the converted files (Evander's cndCheck, cndtopoplot, cndtopoplotScenarios)
% cndCheck checks each file on its own: the cross-file check also flags
% valid CND (e.g. the lab's own datasets), where stimulus and EEG can have
% different sampling rates and lengths.
stimFile = stimFileOf(eegFilenames(1).name);
[~,~,stimOK] = cndCheck(stimFile,[],0);
[~,~,eegOK]  = cndCheck([],[cndFolder,eegFilenames(1).name],0);
checkText = {'has problems (run cndCheck with verbose = 1 to see them)', 'passed'};
fprintf('cndCheck: %s %s | %s %s\n', stimFile(length(cndFolder)+1:end), checkText{stimOK+1}, eegFilenames(1).name, checkText{eegOK+1});
load(stimFile,'stim')
fprintf('%s: %d subjects, %d trials, features: %s\n', datasetName, nSubs, ...
    size(stim.data,2), strjoin(stim.names,', '));

% Electrode layout: are the positions right? (converted datasets may take
% them from a standard cap, bids2cnd.py: montage)
firstSub = load([cndFolder,eegFilenames(1).name],'eeg');
cndtopoplot([], firstSub.eeg.chanlocs, 'labels', 'on', 'hover', 'off', ...
    'title', ['Electrode layout - ',datasetName]);
print(gcf,[resultFolder,'check_electrodeLayout.png'],'-dpng','-r150');
clear firstSub

% Data quality before any analysis: each electrode's SD relative to the
% median electrode, one map per subject (slider). Noisy electrodes go
% towards 3, flat ones towards 0; suspicious ones are listed below. Reads
% every dataSub*.mat in the dataset folder once.
cndtopoplotScenarios('channelStd', 'dataFolder', cndFolder);

%% 2. Preprocessing (same steps as CNSP2025_EEGpreprocessing.m)
if ~exist([cndFolder,freqBandName],'dir'), mkdir([cndFolder,freqBandName]); end
for sub = 1:nSubs
    eegPreFilename = [cndFolder,freqBandName,'/pre_',eegFilenames(sub).name];
    if exist(eegPreFilename,'file') && ~redoPreprocessing
        disp(['Already preprocessed: ',eegFilenames(sub).name])
        continue
    end
    disp(['Preprocessing ',eegFilenames(sub).name])
    eeg = importdata([cndFolder,eegFilenames(sub).name]);
    eeg = cndPreprocess(eeg,freqBand,downFs);
    save(eegPreFilename,'eeg')
end

%% 3. Forward TRF (same steps as CNSP2025_forwardTRF_example1.m)
clear rAll rAllElec modelAll
resAll = cell(1,nSubs);
figure('Name',['Forward TRF - ',datasetName],'Color','w');
for sub = 1:nSubs
    disp(['Forward TRF: ',eegFilenames(sub).name])
    load([cndFolder,freqBandName,'/pre_',eegFilenames(sub).name],'eeg')
    load(stimFileOf(eegFilenames(sub).name),'stim')
    resAll{sub} = cndForwardTRF(eeg,stim,opt);
    rAll(sub) = resAll{sub}.rAll;
    rAllElec(:,sub) = resAll{sub}.rAllElec;
    modelAll(sub) = resAll{sub}.model;
    mTRF_plotForwardTRF(resAll{sub}.eeg,modelAll,rAllElec);
    drawnow;
end
disp(['Mean r = ',num2str(mean(rAll))])
trfFig = gcf;

% Saving results in the same format as CNSP2025_forwardTRF_example1.m
chanlocs = resAll{1}.eeg.chanlocs;
resultsFile = sprintf('%sTRF_nSub%d_condIdx%d_stimIdx%d',resultFolder,nSubs,condIdx,stimIdx);
save([resultsFile,'.mat'],'modelAll','rAll','rAllElec','chanlocs')
savefig(trfFig,[resultsFile,'.fig'])
print(trfFig,[resultsFile,'.png'],'-dpng','-r150');
fprintf('\n%-16s %8s %8s\n','Subject','r','lambda');
for sub = 1:nSubs
    fprintf('%-16s %8.4f %8g\n', erase(eegFilenames(sub).name,'.mat'), rAll(sub), resAll{sub}.bestLambda);
end
fprintf('Results saved in %s\n', resultFolder);

%% 4. Result figures (Evander's functions)
% Prediction r and TRF on the scalp, TRF with SEM at the best electrodes,
% and the interactive TRF-peak viewer. Each figure is one line in
% convertedAnalysis_utils/cndResultFigures.m: change it there.
% PNGs (the non-interactive figures) go to resultFolder.
cndResultFigures([resultsFile,'.mat'], resultFolder);

%% 5. Optional: compare with the same person in a CND made by the lab
% Speech envelope, forward TRF and prediction-r maps, lab vs converted
% (convertedAnalysis_utils/cndCompareWithLab.m). Figures go to resultFolder.
if ~isempty(refDatasetName)
    convFile = sprintf('dataSub%d.mat',convSubject);
    convIdx = find(strcmp({eegFilenames.name},convFile),1);
    if isempty(convIdx), error('%s is not among the analysed subjects of %s', convFile, datasetName); end
    conv = struct('name',datasetName, 'file',convFile, 'stimFile',stimFileOf(convFile), 'res',resAll{convIdx});
    ref = struct('name',refDatasetName, 'folder',[dataMainFolder,refDatasetName,dataCNDSubfolder], 'subject',refSubject);
    cndCompareWithLab(conv, ref, opt, freqBand, resultFolder);
end
