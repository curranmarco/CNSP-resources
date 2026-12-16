function cndResultFigures(resultsFile, saveFolder)
%CNDRESULTFIGURES  Ready-made figures of a forward-TRF result (Evander's functions).
%   cndResultFigures(resultsFile, saveFolder)
%
%   resultsFile : .mat saved by the forward-TRF step (modelAll, rAll,
%                 rAllElec, chanlocs), the same format as
%                 CNSP2025_forwardTRF_example1.m.
%   saveFolder  : folder for the PNGs ('' = do not save). Interactive
%                 figures (slider, click) are not saved: use them on screen.
%
%   The figures, one line each below (copy a line into your own script to
%   change its options; see "help <function>" for the options):
%     1. Prediction r on the scalp, mean over subjects    cndtopoplotScenarios('meanR')     -> PNG
%     2. Prediction r on the scalp, one map per subject   cndtopoplotScenarios('subjectR')  (slider)
%     3. TRF on the scalp at its strongest peaks          cndtopoplotScenarios('trfPeaks')  (slider)
%     4. TRF at the 3 best-predicted electrodes, +/- SEM  mTRF_plotTRFWeightsSEM            -> PNG
%     5. TRF peaks and troughs at the same 3 electrodes;
%        click on the TRF to see the scalp map then       mTRF_plotTRFPeaks                 (interactive)
%
%   With one subject, figures 2 and 4 have nothing to compare across
%   subjects (one map; no SEM shading): they show what a full dataset gives.
%
%   Functions by Evander (CNSP), in ../libs/cnsp_utils and ../libs/cnsp_utils/cnd.

    if nargin < 2, saveFolder = ''; end
    S = load(resultsFile, 'modelAll', 'rAllElec', 'chanlocs');
    nSubs = size(S.rAllElec, 2);
    if nSubs == 1
        disp('Note: one subject, so the per-subject maps and the SEM shading show a single subject.')
    end

    % 1. Prediction r on the scalp, mean over subjects
    cndtopoplotScenarios('meanR', 'resultsFile', resultsFile);
    savePNG(gcf, saveFolder, 'figure1_predictionR_scalp');

    % 2. Prediction r on the scalp, one map per subject (slider)
    cndtopoplotScenarios('subjectR', 'resultsFile', resultsFile);

    % 3. TRF weights on the scalp at the 3 strongest peaks of the TRF
    %    Global Field Power (slider: one map per peak)
    cndtopoplotScenarios('trfPeaks', 'resultsFile', resultsFile, 'nPeaks', 3);

    % 4. TRF waveform at the 3 best-predicted electrodes, mean +/- SEM
    [~, order] = sort(mean(S.rAllElec, 2), 'descend');
    bestChannels = {S.chanlocs(order(1:min(3, numel(order)))).labels};
    fig = figure('Color', 'w', 'Name', 'TRF at the best electrodes');
    mTRF_plotTRFWeightsSEM(S.modelAll, S.chanlocs, 1, bestChannels, 1, 14);
    savePNG(fig, saveFolder, 'figure4_TRF_bestElectrodes_SEM');

    % 5. TRF peaks and troughs at the same 3 electrodes (interactive: click
    %    on the TRF). Not all electrodes: with average reference their mean is 0.
    t = S.modelAll(1).t;
    mTRF_plotTRFPeaks(S.modelAll, S.chanlocs, 'channels', bestChannels, 'nPeaks', 3, 'nTroughs', 2, ...
        'timeRange', [t(1) t(end)], 'figTitle', 'TRF peaks: click on the TRF to see the scalp map');
end

function savePNG(fig, folder, name)
    if isempty(folder), return, end
    if ~exist(folder, 'dir'), mkdir(folder); end
    print(fig, fullfile(folder, [name, '.png']), '-dpng', '-r150');
end
