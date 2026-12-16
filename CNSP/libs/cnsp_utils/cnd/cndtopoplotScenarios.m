function cndtopoplotScenarios(scenario, varargin)
% CNDTOPOPLOTSCENARIOS Ready-made topoplots of CND data and CNSP TRF results
%
%   Fixed "scenarios" built on cndtopoplot, so that new users can see
%   typical scalp maps of their own data without touching any code. Each
%   scenario is a short local function below: once a user wants to change
%   something, they copy its cndtopoplot(...) call into their own script
%   and edit the options there.
%
%   Run it after CNSP2025_forwardTRF_example1.m, from the
%   standardAnalysisScripts folder, with no changes:
%       cndtopoplotScenarios('all')
%
% USAGE
%   cndtopoplotScenarios(scenario)
%   cndtopoplotScenarios(scenario, 'Name', value, ...)
%
% SCENARIOS
%   'layout'       Electrode layout with labels (check the cap / chanlocs)
%   'meanR'        Group-average EEG prediction correlation per electrode
%   'subjectR'     Prediction correlation per electrode, one frame per subject
%   'trfLatencies' Group-average TRF weights at fixed time-latencies
%   'trfPeaks'     Group-average TRF weights at the peaks of the TRF
%                  Global Field Power (GFP)
%   'compareR'     Prediction correlations of two results files and their
%                  difference (e.g., envelope vs word-onset TRF)
%   'channelStd'   Data-quality check on CND data (no TRF needed): standard
%                  deviation of every electrode, one frame per subject
%   'all'          Every scenario that the available inputs allow
%
% OPTIONS (name-value pairs)
%   'resultsFile'  TRF results .mat saved by the CNSP forward TRF script
%                  (variables modelAll, rAllElec, chanlocs).
%                  Default: newest ./resultFigures/*/TRF_*.mat
%   'compareFile'  Second results file, for 'compareR'
%   'dataFolder'   dataCND folder, for 'channelStd'
%                  Default: ../datasets/LalorNatSpeech/dataCND/
%   'latencies'    Latencies in ms for 'trfLatencies'
%                  Default: [0 50 100 150 200 300]
%   'feature'      Stimulus-feature index of the TRF to plot (default: 1)
%   'nPeaks'       Number of GFP peaks for 'trfPeaks' (default: 3)
%   'peakWindow'   Latency window in ms for peak search (default: [0 400])
%
% EXAMPLES
%   cndtopoplotScenarios('meanR')
%   cndtopoplotScenarios('trfLatencies', 'latencies', [50 100 200])
%   cndtopoplotScenarios('compareR', ...
%       'resultsFile', './resultFigures/1-8Hz/TRF_nSub19_condIdx1_stimIdx1.mat', ...
%       'compareFile', './resultFigures/1-8Hz/TRF_nSub19_condIdx1_stimIdx2.mat')
%   cndtopoplotScenarios('channelStd', 'dataFolder', '../datasets/diliBach/dataCND/')
%
% DEPENDENCIES
%   cndtopoplot.m and EEGLAB's topoplot (both on the CNSP path after
%   addPathDependencies.m)
%
% CNSP initiative - Version 0.1, 26/10/2026

    if nargin < 1 || isempty(scenario)
        scenario = 'all';
    end

    p = inputParser;
    addParameter(p, 'resultsFile', '', @ischar);
    addParameter(p, 'compareFile', '', @ischar);
    addParameter(p, 'dataFolder', '../datasets/LalorNatSpeech/dataCND/', @ischar);
    addParameter(p, 'latencies', [0 50 100 150 200 300], @isnumeric);
    addParameter(p, 'feature', 1, @(x) isnumeric(x) && isscalar(x) && x >= 1);
    addParameter(p, 'nPeaks', 3, @(x) isnumeric(x) && isscalar(x) && x >= 1);
    addParameter(p, 'peakWindow', [0 400], @(x) isnumeric(x) && numel(x) == 2);
    parse(p, varargin{:});
    opt = p.Results;

    resultScenarios = {'layout', 'meanR', 'subjectR', 'trfLatencies', 'trfPeaks'};

    switch lower(scenario)
        case 'all'
            res = loadResults(opt.resultsFile);
            for i = 1:numel(resultScenarios)
                runResultScenario(resultScenarios{i}, res, opt);
            end
            if ~isempty(opt.compareFile)
                scenarioCompareR(res, loadResults(opt.compareFile));
            end
            if exist(opt.dataFolder, 'dir')
                scenarioChannelStd(opt.dataFolder);
            else
                fprintf('Skipping ''channelStd'': folder not found (%s)\n', opt.dataFolder);
            end
        case lower(resultScenarios)
            runResultScenario(scenario, loadResults(opt.resultsFile), opt);
        case 'comparer'
            if isempty(opt.compareFile)
                error('cndtopoplotScenarios:compareFile', ...
                    '''compareR'' needs a second results file: add ''compareFile'', path');
            end
            scenarioCompareR(loadResults(opt.resultsFile), loadResults(opt.compareFile));
        case 'channelstd'
            scenarioChannelStd(opt.dataFolder);
        otherwise
            error('cndtopoplotScenarios:unknown', ...
                'Unknown scenario ''%s''. Type "help cndtopoplotScenarios" for the list.', scenario);
    end
end

% =========================================================================
% SCENARIOS - each one is a fixed cndtopoplot call that users can copy
% =========================================================================

function runResultScenario(name, res, opt)
    switch lower(name)
        case 'layout',       scenarioLayout(res);
        case 'meanr',        scenarioMeanR(res);
        case 'subjectr',     scenarioSubjectR(res);
        case 'trflatencies', scenarioTRFLatencies(res, opt);
        case 'trfpeaks',     scenarioTRFPeaks(res, opt);
    end
end

function scenarioLayout(res)
% Where each electrode is, with its label. Useful to check that chanlocs
% match the cap before reading any result.
    cndtopoplot([], res.chanlocs, 'title', 'Electrode layout', ...
        'labels', 'on', 'hover', 'off');
end

function scenarioMeanR(res)
% Group-average prediction correlation: which electrodes the TRF predicts best.
    meanR = mean(res.rAllElec, 2)';
    lim = max(abs(meanR));
    cndtopoplot(meanR, res.chanlocs, ...
        'title', sprintf('Mean prediction correlation (N = %d)', res.nSubs), ...
        'legend', 'r', 'clim', [-lim lim], 'hover', 'on');
end

function scenarioSubjectR(res)
% One map per subject (slider / mouse scroll), all on the same colour scale.
    rSub = res.rAllElec';                       % subjects x channels
    lim = max(abs(rSub(:)));
    labels = cell(1, res.nSubs);
    for s = 1:res.nSubs
        labels{s} = sprintf('Subject %d/%d, mean r = %.3f', s, res.nSubs, mean(rSub(s, :)));
    end
    cndtopoplot(rSub, res.chanlocs, 'title', 'Prediction correlation', ...
        'legend', 'r', 'frameLabels', labels, 'clim', [-lim lim]);
end

function scenarioTRFLatencies(res, opt)
% Average TRF weights at fixed latencies, e.g., to follow the response
% from 0 to 300 ms. Same colour scale for every latency.
    [W, t] = averageTRF(res, opt.feature);       % lags x channels
    idx = zeros(1, numel(opt.latencies));
    labels = cell(1, numel(opt.latencies));
    for i = 1:numel(opt.latencies)
        [~, idx(i)] = min(abs(t - opt.latencies(i)));
        labels{i} = sprintf('%g ms', t(idx(i)));
    end
    frames = W(idx, :);
    lim = max(abs(frames(:)));
    cndtopoplot(frames, res.chanlocs, ...
        'title', sprintf('TRF weights, feature %d', opt.feature), ...
        'legend', 'TRF weight (a.u.)', 'frameLabels', labels, 'clim', [-lim lim]);
end

function scenarioTRFPeaks(res, opt)
% Average TRF weights at the main peaks of the Global Field Power (spread
% of the weights across electrodes). GFP never cancels out, unlike the mean
% across electrodes, so it finds peaks of opposite polarity over the scalp.
    [W, t] = averageTRF(res, opt.feature);
    gfp = std(W, 0, 2);                          % one value per latency
    inWin = find(t >= opt.peakWindow(1) & t <= opt.peakWindow(2));
    g = gfp(inWin);
    isPeak = [false; g(2:end-1) > g(1:end-2) & g(2:end-1) >= g(3:end); false];
    peakIdx = inWin(isPeak);
    if isempty(peakIdx)
        [~, k] = max(g);
        peakIdx = inWin(k);
    end
    [~, order] = sort(gfp(peakIdx), 'descend');
    peakIdx = sort(peakIdx(order(1:min(opt.nPeaks, numel(order)))));

    labels = cell(1, numel(peakIdx));
    for i = 1:numel(peakIdx)
        labels{i} = sprintf('GFP peak %d at %g ms', i, t(peakIdx(i)));
        fprintf('TRF GFP peak %d: %g ms (GFP = %.3f)\n', i, t(peakIdx(i)), gfp(peakIdx(i)));
    end
    frames = W(peakIdx, :);
    lim = max(abs(frames(:)));
    cndtopoplot(frames, res.chanlocs, ...
        'title', sprintf('TRF weights at GFP peaks, feature %d', opt.feature), ...
        'legend', 'TRF weight (a.u.)', 'frameLabels', labels, 'clim', [-lim lim]);
end

function scenarioCompareR(resA, resB)
% Two analyses side by side (frames 1 and 2) and their difference (frame 3).
    rA = mean(resA.rAllElec, 2)';
    rB = mean(resB.rAllElec, 2)';
    if numel(rA) ~= numel(rB)
        error('cndtopoplotScenarios:channels', 'The two results files have different numbers of channels');
    end
    frames = [rA; rB; rA - rB];
    lim = max(abs(frames(:)));
    labels = {['A: ', resA.name], ['B: ', resB.name], 'A - B'};
    cndtopoplot(frames, resA.chanlocs, 'title', 'Mean prediction correlation', ...
        'legend', 'r', 'frameLabels', labels, 'clim', [-lim lim]);
end

function scenarioChannelStd(dataFolder)
% Data quality before any analysis: standard deviation of every electrode
% across all trials, relative to the median electrode, one frame per
% subject. 1 = typical; noisy electrodes go towards 3 (values above 3 are
% capped so a single very noisy electrode does not distort the whole map);
% flat electrodes go towards 0. Suspicious electrodes are also listed in
% the Command Window.
    files = dir(fullfile(dataFolder, 'dataSub*.mat'));
    if isempty(files)
        error('cndtopoplotScenarios:noData', 'No dataSub*.mat files in %s', dataFolder);
    end
    chanlocs = [];
    allStd = [];
    labels = cell(1, numel(files));
    for s = 1:numel(files)
        fprintf('Loading %s\n', files(s).name);
        neural = loadNeural(fullfile(dataFolder, files(s).name));
        x = cell2mat(neural.data(:));            % all samples x channels
        sd = std(double(x), 0, 1);
        allStd(s, :) = min(sd / median(sd), 3); %#ok<AGROW>
        if isempty(chanlocs) && isfield(neural, 'chanlocs')
            chanlocs = neural.chanlocs;
        end
        labels{s} = files(s).name;
        bad = find(sd > 3 * median(sd) | sd < median(sd) / 10);
        if ~isempty(bad)
            badLabels = arrayfun(@(c) sprintf('%d', c), bad, 'UniformOutput', false);
            if ~isempty(chanlocs)
                badLabels = {chanlocs(bad).labels};
            end
            fprintf('  Possible bad channels in %s: %s\n', files(s).name, strjoin(badLabels, ', '));
        end
    end
    if isempty(chanlocs)
        error('cndtopoplotScenarios:noChanlocs', 'The CND files have no chanlocs field');
    end
    cndtopoplot(allStd, chanlocs, 'title', 'Electrode SD relative to median', ...
        'legend', 'SD / median SD', 'frameLabels', labels, 'clim', [0 3]);
end

% =========================================================================
% HELPERS
% =========================================================================

function res = loadResults(resultsFile)
    if isempty(resultsFile)
        resultsFile = newestResultsFile('resultFigures');
    end
    if ~exist(resultsFile, 'file')
        error('cndtopoplotScenarios:noResults', 'Results file not found: %s', resultsFile);
    end
    fprintf('Using results file: %s\n', resultsFile);
    S = load(resultsFile);
    required = {'modelAll', 'rAllElec', 'chanlocs'};
    for i = 1:numel(required)
        if ~isfield(S, required{i})
            error('cndtopoplotScenarios:resultsFile', ...
                '%s does not contain ''%s''. Was it saved by the CNSP forward TRF script?', ...
                resultsFile, required{i});
        end
    end
    res = S;
    res.nSubs = size(S.rAllElec, 2);
    [~, res.name] = fileparts(resultsFile);
end

function f = newestResultsFile(rootFolder)
    f = '';
    newest = -Inf;
    subs = dir(rootFolder);
    for i = 1:numel(subs)
        if subs(i).isdir && ~strcmp(subs(i).name(1), '.')
            files = dir(fullfile(rootFolder, subs(i).name, 'TRF_*.mat'));
            for j = 1:numel(files)
                if files(j).datenum > newest
                    newest = files(j).datenum;
                    f = fullfile(rootFolder, subs(i).name, files(j).name);
                end
            end
        end
    end
    if isempty(f)
        error('cndtopoplotScenarios:noResults', ...
            ['No TRF_*.mat found in ./%s/*/. Run CNSP2025_forwardTRF_example1.m first, ', ...
             'or pass ''resultsFile'', path'], rootFolder);
    end
end

function [W, t] = averageTRF(res, feature)
% Group-average TRF for one feature: lags x channels. Each subject's
% weights are normalised by their standard deviation first, as in the
% CNSP function mTRFmodelAvg(models, 1).
    m1 = res.modelAll(1);
    if ndims(m1.w) == 3                            % features x lags x channels
        if feature > size(m1.w, 1)
            error('cndtopoplotScenarios:feature', 'The TRF has only %d feature(s)', size(m1.w, 1));
        end
        getW = @(w) reshape(w(feature, :, :), size(w, 2), size(w, 3));
    else                                           % lags x channels (single feature)
        getW = @(w) w;
    end
    W = zeros(size(getW(m1.w)));
    for s = 1:numel(res.modelAll)
        w = res.modelAll(s).w;
        W = W + getW(w) / std(w(:));
    end
    W = W / numel(res.modelAll);
    t = m1.t(:);
    if size(W, 1) ~= numel(t)
        W = W';
    end
end

function neural = loadNeural(fileName)
% A CND neural file holds one struct with a 'data' field (eeg, meg, ...).
    S = load(fileName);
    names = fieldnames(S);
    neural = [];
    for i = 1:numel(names)
        if isstruct(S.(names{i})) && isfield(S.(names{i}), 'data')
            neural = S.(names{i});
            return
        end
    end
    error('cndtopoplotScenarios:neural', 'No neural struct with a data field in %s', fileName);
end
