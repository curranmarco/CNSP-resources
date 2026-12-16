% Cognition and Natural Sensory Processing (CNSP) open-science initiative
% Forward TRF on a dataset converted from BIDS
%
% This script runs the CNSP preprocessing and forward-TRF analysis (the
% same steps and settings as CNSP2025_EEGpreprocessing.m and
% CNSP2025_forwardTRF_example1.m) on a dataset converted from BIDS with
% ../libs/cnd_bids_converter/bids2cnd.py. Optionally, it also compares one
% converted subject with the same person in a CND made by the lab.
%
% To analyse another dataset:
%   1. convert it with bids2cnd.py (see ../libs/cnd_bids_converter/README.md);
%   2. set datasetName below to the same name;
%   3. run this script (or section by section, Ctrl/Cmd+Enter).
%
% The repository includes one converted subject as an example
% (../datasets/ds004408/: OpenNeuro ds004408, sub-004, runs 1-2).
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
nSubs = length(eegFilenames);
if nSubs == 0
    error('No dataSub*.mat in %s. Convert the dataset first with bids2cnd.py.', ...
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

%% 1. Check the converted files (cndCheck)
% Each file is checked on its own: the cross-file check also flags valid
% CND (e.g. the lab's own datasets), where stimulus and EEG can have
% different sampling rates and lengths.
stimFile = stimFileOf(eegFilenames(1).name);
[~,~,stimOK] = cndCheck(stimFile,[],0);
[~,~,eegOK]  = cndCheck([],[cndFolder,eegFilenames(1).name],0);
checkText = {'has problems (run cndCheck with verbose = 1 to see them)', 'passed'};
fprintf('cndCheck: %s %s | %s %s\n', stimFile(length(cndFolder)+1:end), checkText{stimOK+1}, eegFilenames(1).name, checkText{eegOK+1});
load(stimFile,'stim')
fprintf('%s: %d subjects, %d trials, features: %s\n', datasetName, nSubs, ...
    size(stim.data,2), strjoin(stim.names,', '));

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

% Saving results in the same format as CNSP2025_forwardTRF_example1.m
chanlocs = resAll{1}.eeg.chanlocs;
resultsFile = sprintf('%sTRF_nSub%d_condIdx%d_stimIdx%d',resultFolder,nSubs,condIdx,stimIdx);
save([resultsFile,'.mat'],'modelAll','rAll','rAllElec','chanlocs')
savefig([resultsFile,'.fig'])
fprintf('\n%-16s %8s %8s\n','Subject','r','lambda');
for sub = 1:nSubs
    fprintf('%-16s %8.4f %8g\n', erase(eegFilenames(sub).name,'.mat'), rAll(sub), resAll{sub}.bestLambda);
end
fprintf('Results saved in %s\n', resultFolder);

%% 4. Optional: compare with the same person in a CND made by the lab
if ~isempty(refDatasetName)
    refFolder = [dataMainFolder,refDatasetName,dataCNDSubfolder];
    refFile = sprintf('dataSub%d.mat',refSubject);
    convFile = sprintf('dataSub%d.mat',convSubject);
    convIdx = find(strcmp({eegFilenames.name},convFile),1);
    if isempty(convIdx), error('%s is not in %s', convFile, cndFolder); end
    refStim = load([refFolder,'dataStim.mat'],'stim'); refStim = refStim.stim;
    load(stimFileOf(convFile),'stim')

    % 4a. Speech envelope: ours (from the BIDS audio) vs the lab's, same stimuli
    stimIdxs = 1:size(stim.data,2);
    if isfield(stim,'stimIdxs'), stimIdxs = double(stim.stimIdxs(:)'); end
    envConv = cndFindFeature(stim,'envelope');
    envRef  = cndFindFeature(refStim,'envelope');
    fprintf('\nSpeech envelope, ours vs %s (same audio segments):\n', refDatasetName);
    for k = 1:length(stimIdxs)
        a = double(refStim.data{envRef,stimIdxs(k)}(:));
        b = double(stim.data{envConv,k}(:));
        n = min(length(a),length(b));
        fprintf('  segment %d: r = %.4f | scale ours/lab = %.4f | length %d vs %d samples\n', ...
            stimIdxs(k), pearsonR(a(1:n),b(1:n)), (a(1:n)'*b(1:n))/(a(1:n)'*a(1:n)), length(b), length(a));
    end
    a = double(refStim.data{envRef,stimIdxs(1)}(:));
    b = double(stim.data{envConv,1}(:));
    n = min(length(a),length(b));
    win = round(20*stim.fs)+1:round(30*stim.fs);
    fig = figure('Name','Speech envelope: lab vs converted','Color','w','Position',[50 50 1100 400]);
    subplot(1,3,[1 2]); hold on
    plot((win-1)/stim.fs, a(win), 'k', 'LineWidth', 2);
    plot((win-1)/stim.fs, b(win), 'r--', 'LineWidth', 1.5);
    xlabel('Time (s)'); ylabel('Envelope'); grid on; box on
    legend({['Lab (',refDatasetName,')'],['Converted (',datasetName,')']},'Location','northeast','Interpreter','none');
    title(sprintf('Segment %d, 20-30 s', stimIdxs(1)));
    subplot(1,3,3);
    plot(a(1:5:n), b(1:5:n), '.', 'MarkerSize', 4); hold on
    lims = [min([a;b]) max([a;b])]; plot(lims, lims, 'k--'); axis([lims lims]); axis square
    xlabel('Lab'); ylabel('Converted'); grid on; box on
    title(sprintf('Sample by sample (r = %.4f)', pearsonR(a(1:n),b(1:n))));
    figTitle(sprintf('Speech envelope: %s vs %s', refDatasetName, datasetName));
    print(fig,[resultFolder,'compare_speechEnvelope.png'],'-dpng','-r150');

    % 4b. Forward TRF: the lab's subject on the same stimuli vs the converted subject
    refPre = [refFolder,freqBandName,'/pre_',refFile];
    if ~exist(refPre,'file') || redoPreprocessing
        disp(['Preprocessing ',refDatasetName,' ',refFile])
        eeg = importdata([refFolder,refFile]);
        eeg = cndPreprocess(eeg,freqBand,downFs);
        if ~exist([refFolder,freqBandName],'dir'), mkdir([refFolder,freqBandName]); end
        save(refPre,'eeg')
    end
    load(refPre,'eeg')
    optRef = opt; optRef.trials = stimIdxs;    % the lab's trials with the same audio, same settings
    resRef = cndForwardTRF(eeg,refStim,optRef);
    resConv = resAll{convIdx};
    cmp = mTRF_plotTRFComparison(resRef, resConv, [], ...
        sprintf('%s subject %d', refDatasetName, refSubject), ...
        sprintf('%s %s', datasetName, erase(convFile,'.mat')), ...
        sprintf('Forward TRF (stimIdx %d, %s): lab CND vs converted', stimIdx, freqBandName), ...
        [resultFolder,'compare_TRF']);
    fprintf(['\nTRF, lab vs converted:\n  mean r: lab %.4f | converted %.4f\n' ...
             '  GFP peak: lab %d ms | converted %d ms\n  TRF shape r = %.2f | GFP r = %.2f | r-map r = %.2f\n'], ...
        cmp.rLab, cmp.rConv, round(cmp.peakLab), round(cmp.peakConv), cmp.trfShapeR, cmp.gfpR, cmp.rMapR);
end
