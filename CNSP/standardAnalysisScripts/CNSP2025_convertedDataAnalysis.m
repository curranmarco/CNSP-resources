% Cognition and Natural Sensory Processing (CNSP) open-science initiative
% Analysis check on a dataset converted from BIDS to CND
%
% Does a CND made by cnd-mne-converter (from-bids) behave like a CND made
% by the lab? Two checks, both with the standard CNSP tools:
%   Part A - Speech envelope: our envelope (computed from the BIDS audio of
%            OpenNeuro ds004408) against the envelope stored in the lab's
%            LalorNatSpeech CND (same audiobook segments).
%   Part B - Forward TRF: the CNSP preprocessing and forward-TRF steps run on
%            the lab's CND and on each converted CND, same runs, same
%            settings; the standard CNSP figure for each, plus a side-by-side
%            figure per converted dataset.
%            Converted datasets:
%            1. LalorNatSpeech_roundtrip: the lab's subject 10 after
%               CND -> BIDS -> CND (tests the converter, same person).
%            2. ds004408_converted: OpenNeuro ds004408 sub-001 to sub-005,
%               BIDS -> CND with the envelope from the audio (tests external
%               data; runs 1-2 only on this laptop). sub-004 is the same
%               person as the lab's subject 10 (identical EEG), so it is the
%               direct check; the others are different people.
%
% Data needed (already in place on Marco's laptop):
%   ../datasets/LalorNatSpeech/dataCND/             dataSub10.mat, dataStim.mat
%   ../datasets/LalorNatSpeech_roundtrip/dataCND/   dataSub10.mat, dataStim.mat
%       (cnd-mne from-bids repos/demo/cnd_to_bids --subject 10 --task natspeech)
%   ../datasets/ds004408_converted/dataCND/         dataSub1-5.mat, dataStim.mat
%       (cnd-mne from-bids ds004408 --subject 00X --task listening
%        --audio "stimuli/audio{run:02d}.wav" --montage biosemi128
%        --stored-unit uV --output ... --overwrite)
%   ../../../open-datasets/ds004408/stimuli/        audio01.wav (optional, for the waveform)
%
% Run it section by section (Cmd+Enter on Mac), from the
% standardAnalysisScripts folder.
%
% The preprocessing and TRF steps are those of CNSP2025_EEGpreprocessing.m
% and CNSP2025_forwardTRF_example1.m (Giovanni M. Di Liberto), moved into
% functions in convertedAnalysis_utils/ so they can run on two datasets in
% one go. What differs is listed in each function's help.

%% 0. Settings and paths
clear
close all

addpath ../libs/cnsp_utils
addpath ../libs/cnsp_utils/cnd
addpath ../libs/evander_utils               % cndtopoplot (section B5)
addpath ../libs/mTRF-Toolbox_v2/mtrf
addpath ../libs/NoiseTools
addpath ../libs/eeglab
addpath convertedAnalysis_utils
if ~exist('OCTAVE_VERSION','builtin')
    eeglab      % adds EEGLAB's own subfolders (topoplot, interpolation)
    close
else
    addpath(genpath('../libs/eeglab/functions'));
end

dataMainFolder   = '../datasets/';
labDataset       = 'LalorNatSpeech';      % the lab's CND
convDataset      = 'ds004408_converted';  % our CND converted from OpenNeuro BIDS (Part A uses its envelope)
audioFolder      = '../../../open-datasets/ds004408/stimuli/';
refChanlocs      = '../datasets/LalorNatSpeech/chanlocs128.mat';
trials           = [1 2];   % runs present in both (ds004408 has runs 1-2 on this laptop)

% Part B: converted datasets, the subject file in each, their labels, and
% which trials to use ([] = all trials). The lab data are run on the same
% trials each time.
convDatasets = {'LalorNatSpeech_roundtrip', 'ds004408_converted', 'ds004408_converted', ...
                'ds004408_converted', 'ds004408_converted', 'ds004408_converted'};
convSubFiles = {'dataSub10.mat', 'dataSub4.mat', 'dataSub1.mat', 'dataSub2.mat', 'dataSub3.mat', 'dataSub5.mat'};
convLabels   = {'Lab subject 10 after CND -> BIDS -> CND', ...
                'ds004408 sub-004 (= lab subject 10, OpenNeuro BIDS -> CND)', ...
                'ds004408 sub-001 (OpenNeuro BIDS -> CND)', 'ds004408 sub-002 (OpenNeuro BIDS -> CND)', ...
                'ds004408 sub-003 (OpenNeuro BIDS -> CND)', 'ds004408 sub-005 (OpenNeuro BIDS -> CND)'};
convTrials   = {[], [1 2], [1 2], [1 2], [1 2], [1 2]};
convTags     = cellfun(@(d,f) [d,'_',erase(f,'.mat')], convDatasets, convSubFiles, 'UniformOutput', false);
redoPreprocessing = true;   % true: every dataset goes through exactly the same preprocessing code here

% Same values as the CNSP standard scripts
downFs    = 64;             % Hz
freqBand  = 5;              % 1-8 Hz
reRefType = 'Avg';          % 'Mastoids' is not possible: the converted CND has no mastoid channels
opt.tmin = -100; opt.tmax = 600;
opt.lambdas = [1e-4,1e-3,1e-2,1e-1,1e0,1e1,1e2,1e3,1e4];
opt.stimIdx = 1;            % 1 = speech envelope in both datasets
opt.condIdx = 1;
opt.reRefType = reRefType;
opt.downFs = downFs;

[freqBandName,~] = getFreqParams(freqBand);
labFolder  = [dataMainFolder,labDataset,'/dataCND/'];
convFolder = [dataMainFolder,convDataset,'/dataCND/'];
outFolder = ['resultFigures/',freqBandName,'/convertedCheck/'];
if ~exist(outFolder,'dir'), mkdir(outFolder); end

%% A1. Speech envelope: load both
load([labFolder,'dataStim.mat'],'stim'); stimLab = stim;
load([convFolder,'dataStim.mat'],'stim'); stimConv = stim;
envLabIdx  = findFeature(stimLab,'envelope');
envConvIdx = findFeature(stimConv,'envelope');
fprintf('Lab envelope feature: "%s" | ours: "%s" | fs %g Hz vs %g Hz\n', ...
    stimLab.names{envLabIdx}, stimConv.names{envConvIdx}, stimLab.fs, stimConv.fs);

envR = zeros(1,length(trials)); envScale = envR; envRelDiff = envR;
for k = 1:length(trials)
    tr = trials(k);
    a = double(stimLab.data{envLabIdx,tr}(:));
    b = double(stimConv.data{envConvIdx,tr}(:));
    lastSound = find(b,1,'last');
    n = min(length(a),length(b));
    envR(k)      = pearsonR(a(1:n),b(1:n));
    envScale(k)  = (a(1:n)'*b(1:n))/(a(1:n)'*a(1:n));   % best single factor: ours ~ envScale * lab
    envRelDiff(k)= 100*norm(b(1:n)/envScale(k)-a(1:n))/norm(a(1:n));
    fprintf(['Run %d: r = %.4f | ours = %.4f x lab (1 = same scale) | difference = %.2f%% of the lab envelope\n' ...
             '       lengths: lab %d samples, ours %d samples (sound ends at %.2f s)\n'], ...
        tr, envR(k), envScale(k), envRelDiff(k), length(a), length(b), lastSound/stimConv.fs);
end

%% A2. Speech envelope figure
fs = stimLab.fs;
tr = trials(1);
a = double(stimLab.data{envLabIdx,tr}(:));
b = double(stimConv.data{envConvIdx,tr}(:));
n = min(length(a),length(b)); a = a(1:n); b = b(1:n);   % both as stored (same scale)
win = [20 30];                                 % seconds to zoom in on
idx = (round(win(1)*fs)+1):round(win(2)*fs);
t = (idx-1)/fs;
scaleBy = max(a(idx));                         % one scale for both envelopes (after removing the factor)

fig = figure('Name','Speech envelope: lab CND vs converted','Color','w','Position',[50 50 1100 800]);

subplot(3,2,[1 2]); hold on
audioFile = sprintf('%saudio%02d.wav',audioFolder,tr);
if exist(audioFile,'file')
    [wav,fsAudio] = audioread(audioFile);
    wav = wav(:,1);
    aIdx = (round(win(1)*fsAudio)+1):round(win(2)*fsAudio);
    aIdx = aIdx(1:10:end);
    plot((aIdx-1)/fsAudio, wav(aIdx)/max(abs(wav(aIdx))), 'Color',[0.8 0.8 0.8]);
end
plot(t, a(idx)/scaleBy, 'k', 'LineWidth', 2);
plot(t, b(idx)/scaleBy, 'r--', 'LineWidth', 1.5);
xlim(win); ylim([-1 1.2]);
xlabel('Time (s)'); ylabel('Amplitude (normalised)');
title(sprintf('Run %d: audio (grey), lab envelope (black), ours (red dashed; ours = %.4f x lab)', tr, envScale(1)));
legendItems = {'Lab CND envelope','Our envelope (from BIDS audio)'};
if exist('wav','var'), legendItems = [{'Audio'}, legendItems]; end
legend(legendItems,'Location','northeast'); grid on; box on

subplot(3,2,[3 4]);
tAll = (0:n-1)/fs;
plot(tAll, (b-a)/scaleBy, 'Color',[0.6 0 0]); hold on
plot([0 tAll(end)],[0 0],'k:');
xlim([0 tAll(end)]); ylim([-1 1]);
xlabel('Time (s)'); ylabel('Ours - lab (same scale)');
title(sprintf('Run %d: difference over the whole run, same scale as above (%.2f%% of the lab envelope)', tr, envRelDiff(1))); grid on; box on

subplot(3,2,5);
k = 1:5:n;
plot(a(k), b(k), '.', 'Color',[0.2 0.2 0.8], 'MarkerSize',4); hold on
lims = [min([a;b]) max([a;b])];
plot(lims, lims, 'k--');
axis([lims lims]); axis square
xlabel('Lab envelope'); ylabel('Our envelope');
title(sprintf('Run %d: sample by sample (r = %.4f)', tr, envR(1))); grid on; box on

subplot(3,2,6);
bar(envR, 0.5, 'FaceColor',[0.3 0.3 0.3]); hold on
for k = 1:length(trials)
    text(k, envR(k)+0.0005, sprintf('r = %.4f', envR(k)), 'HorizontalAlignment','center','VerticalAlignment','bottom');
end
set(gca,'XTick',1:length(trials),'XTickLabel',arrayfun(@(x) sprintf('Run %d',x),trials,'UniformOutput',false));
ylim([min(0.99, min(envR)-0.002) 1.001]);
ylabel('Correlation (r)'); title('Lab vs ours, per run'); grid on; box on

figTitle('Speech envelope: lab''s LalorNatSpeech CND vs our CND converted from OpenNeuro ds004408');
savefig(fig, [outFolder,'A_speechEnvelope.fig']);
print(fig, [outFolder,'A_speechEnvelope.png'], '-dpng', '-r150');

%% B1. Preprocessing (same steps as CNSP2025_EEGpreprocessing.m, 1-8 Hz only)
allDatasets = [{labDataset}, convDatasets];
allSubFiles = [{'dataSub10.mat'}, convSubFiles];
preFiles = cell(size(allDatasets));
for d = 1:length(allDatasets)
    folder = [dataMainFolder,allDatasets{d},'/dataCND/'];
    eegFile = dir([folder,allSubFiles{d}]);
    preFiles{d} = [folder,freqBandName,'/pre_',eegFile(1).name];
    if exist(preFiles{d},'file') && ~redoPreprocessing
        fprintf('%s: using existing %s\n', allDatasets{d}, preFiles{d});
        continue
    end
    fprintf('%s: preprocessing %s...\n', allDatasets{d}, eegFile(1).name);
    eeg = importdata([folder,eegFile(1).name]);
    [eeg.chanlocs, filled] = ensureChanlocPositions(eeg.chanlocs, refChanlocs);
    if filled
        disp('  Electrode positions were missing (no electrodes.tsv in the BIDS): copied from chanlocs128.mat by label (same BioSemi 128 cap).')
    end
    eeg = cnspPreprocessCND(eeg,freqBand,downFs);
    if ~exist([folder,freqBandName],'dir'), mkdir([folder,freqBandName]); end
    save(preFiles{d},'eeg')
end

%% B2. Forward TRF (same steps as CNSP2025_forwardTRF_example1.m)
stimOf = @(name) load([dataMainFolder,name,'/dataCND/dataStim.mat'],'stim');

disp('--- Lab CND, all trials ---')
load(preFiles{1},'eeg'); S = stimOf(labDataset);
o = opt; o.trials = [];
resLabAll = cnspForwardTRF(eeg, S.stim, o);

resLab = cell(size(convDatasets)); resConv = resLab;
for d = 1:length(convDatasets)
    o = opt; o.trials = convTrials{d};
    if isempty(o.trials)
        resLab{d} = resLabAll;
    elseif d > 1 && isequal(convTrials{d}, convTrials{d-1})
        resLab{d} = resLab{d-1};     % same lab trials as the previous one
    else
        fprintf('--- Lab CND, trials %s ---\n', mat2str(o.trials));
        load(preFiles{1},'eeg'); S = stimOf(labDataset);
        resLab{d} = cnspForwardTRF(eeg, S.stim, o);
    end
    fprintf('--- %s ---\n', convLabels{d});
    load(preFiles{d+1},'eeg'); S = stimOf(convDatasets{d});
    resConv{d} = cnspForwardTRF(eeg, S.stim, o);
end
save([outFolder,'TRF_labVsConverted.mat'],'resLabAll','resLab','resConv','convDatasets','convSubFiles','convLabels','convTrials','opt');

%% B3. The standard CNSP figure for each (mTRF_plotForwardTRF)
fig = figure('Name','CNSP forward TRF - lab CND','Color','w','Position',[50 50 900 700]);
mTRF_plotForwardTRF(resLabAll.eeg, resLabAll.model, resLabAll.rAllElec);
figTitle(sprintf('Lab CND (LalorNatSpeech subject 10), all %d trials', resLabAll.nTrials));
print(fig,[outFolder,'B_TRF_lab_allTrials.png'],'-dpng','-r150');
for d = 1:length(convDatasets)
    if ~isempty(convTrials{d}) && (d == 1 || ~isequal(convTrials{d}, convTrials{d-1}))
        fig = figure('Name',sprintf('CNSP forward TRF - lab CND, trials %s',mat2str(convTrials{d})),'Color','w','Position',[70 70 900 700]);
        mTRF_plotForwardTRF(resLab{d}.eeg, resLab{d}.model, resLab{d}.rAllElec);
        figTitle(sprintf('Lab CND (LalorNatSpeech subject 10), trials %s', mat2str(convTrials{d})));
        print(fig,[outFolder,'B_TRF_lab_trials',sprintf('%d',convTrials{d}),'.png'],'-dpng','-r150');
    end
    fig = figure('Name',['CNSP forward TRF - ',convDatasets{d}],'Color','w','Position',[90 90 900 700]);
    mTRF_plotForwardTRF(resConv{d}.eeg, resConv{d}.model, resConv{d}.rAllElec);
    figTitle(sprintf('%s, %d trials', convLabels{d}, resConv{d}.nTrials));
    print(fig,[outFolder,'B_TRF_',convTags{d},'.png'],'-dpng','-r150');
end

%% B4. Side by side: lab vs each converted dataset
cmp = cell(size(convDatasets));
for d = 1:length(convDatasets)
    if isempty(convTrials{d})
        labLabel = sprintf('Lab, all %d trials', resLab{d}.nTrials); ref = [];
    else
        labLabel = sprintf('Lab, trials %s', mat2str(convTrials{d})); ref = resLabAll;
    end
    cmp{d} = plotLabVsConverted(resLab{d}, resConv{d}, ref, labLabel, convLabels{d}, ...
        sprintf('Forward TRF (envelope, 1-8 Hz): lab CND vs %s', convLabels{d}), ...
        [outFolder,'B_compare_',convTags{d}]);
end

fprintf('\n===== Summary =====\n');
fprintf('Envelope, lab vs ours (ds004408 audio): r = %s; ours = %.4f x lab (1 = same scale)\n', mat2str(envR,4), mean(envScale));
fprintf('Lab, all %d trials: mean r = %.4f\n', resLabAll.nTrials, resLabAll.rAll);
for d = 1:length(convDatasets)
    c = cmp{d};
    fprintf('%s\n   mean r: lab %.4f | converted %.4f  (lambda %g vs %g)\n', convLabels{d}, c.rLab, c.rConv, c.lambdaLab, c.lambdaConv);
    fprintf('   GFP peak: lab %d ms | converted %d ms;  TRF shape r = %.2f; GFP r = %.2f; r-map r = %.2f\n', ...
        round(c.peakLab), round(c.peakConv), c.trfShapeR, c.gfpR, c.rMapR);
end
fprintf('Figures saved in %s\n', outFolder);

%% B5. Interactive: all prediction-r maps in Evander's cndtopoplot (slider = dataset)
rMaps = resLabAll.rAllElec'; frameLabels = {sprintf('Lab, all %d trials',resLabAll.nTrials)};
for d = 1:length(convDatasets)
    if ~isempty(convTrials{d}) && (d == 1 || ~isequal(convTrials{d}, convTrials{d-1}))
        rMaps = [rMaps; resLab{d}.rAllElec']; frameLabels{end+1} = sprintf('Lab, trials %s',mat2str(convTrials{d})); %#ok<AGROW,SAGROW>
    end
    rMaps = [rMaps; resConv{d}.rAllElec']; frameLabels{end+1} = convLabels{d}; %#ok<AGROW,SAGROW>
end
rMax = max(abs(rMaps(:)));
cndtopoplot(rMaps, resLabAll.eeg.chanlocs, ...
    'title', 'Prediction correlation per electrode', 'legend', 'r', ...
    'frameName', 'Dataset', 'frameLabels', frameLabels, 'clim', [-rMax rMax]);
