function cmp = cndCompareWithLab(conv, ref, opt, freqBand, resultFolder)
%CNDCOMPAREWITHLAB  One converted subject vs the same person in a CND made by the lab.
%   cmp = cndCompareWithLab(conv, ref, opt, freqBand, resultFolder)
%
%   conv : converted subject - fields name (dataset name), file
%          (e.g. 'dataSub4.mat'), stimFile (its dataStim file, full path),
%          res (its cndForwardTRF result)
%   ref  : lab subject - fields name (e.g. 'LalorNatSpeech'), folder (its
%          dataCND folder) and subject (number)
%   opt  : the TRF options used for the converted subject (same for both)
%
%   a. Speech envelope: ours (from the BIDS audio) vs the lab's, on the
%      same audio segments (printed per segment, figure saved as PNG)
%   b. Forward TRF of the lab subject on the same stimuli, same settings,
%      side by side with the converted subject (mTRF_plotTRFComparison, PNG)
%   c. Prediction r on the scalp, lab vs converted, in Evander's
%      cndtopoplot (slider between the two maps, same colour scale)

    [freqBandName,~] = getFreqParams(freqBand);
    refFile = sprintf('dataSub%d.mat', ref.subject);
    refStim = load([ref.folder,'dataStim.mat'],'stim'); refStim = refStim.stim;
    stim = load(conv.stimFile,'stim'); stim = stim.stim;
    convLabel = sprintf('%s %s', conv.name, erase(conv.file,'.mat'));
    refLabel = sprintf('%s subject %d', ref.name, ref.subject);

    % a. Speech envelope, same audio segments
    stimIdxs = 1:size(stim.data,2);
    if isfield(stim,'stimIdxs'), stimIdxs = double(stim.stimIdxs(:)'); end
    envConv = cndFindFeature(stim,'envelope');
    envRef  = cndFindFeature(refStim,'envelope');
    fprintf('\nSpeech envelope, ours vs %s (same audio segments):\n', ref.name);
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
    legend({['Lab (',ref.name,')'],['Converted (',conv.name,')']},'Location','northeast','Interpreter','none');
    title(sprintf('Segment %d, 20-30 s', stimIdxs(1)));
    subplot(1,3,3);
    plot(a(1:5:n), b(1:5:n), '.', 'MarkerSize', 4); hold on
    lims = [min([a;b]) max([a;b])]; plot(lims, lims, 'k--'); axis([lims lims]); axis square
    xlabel('Lab'); ylabel('Converted'); grid on; box on
    title(sprintf('Sample by sample (r = %.4f)', pearsonR(a(1:n),b(1:n))));
    figTitle(sprintf('Speech envelope: %s vs %s', ref.name, conv.name));
    print(fig,[resultFolder,'compare_speechEnvelope.png'],'-dpng','-r150');

    % b. Forward TRF: the lab subject on the same stimuli, same settings
    refPre = [ref.folder,freqBandName,'/pre_',refFile];
    if ~exist(refPre,'file')
        disp(['Preprocessing ',ref.name,' ',refFile])
        eeg = importdata([ref.folder,refFile]);
        eeg = cndPreprocess(eeg,freqBand,opt.downFs);
        if ~exist([ref.folder,freqBandName],'dir'), mkdir([ref.folder,freqBandName]); end
        save(refPre,'eeg')
    end
    S = load(refPre,'eeg');
    optRef = opt; optRef.trials = stimIdxs;    % the lab's trials with the same audio
    resRef = cndForwardTRF(S.eeg,refStim,optRef);
    cmp = mTRF_plotTRFComparison(resRef, conv.res, [], refLabel, convLabel, ...
        sprintf('Forward TRF (stimIdx %d, %s): lab CND vs converted', opt.stimIdx, freqBandName), ...
        [resultFolder,'compare_TRF']);
    fprintf(['\nTRF, lab vs converted:\n  mean r: lab %.4f | converted %.4f\n' ...
             '  GFP peak: lab %d ms | converted %d ms\n  TRF shape r = %.2f | GFP r = %.2f | r-map r = %.2f\n'], ...
        cmp.rLab, cmp.rConv, round(cmp.peakLab), round(cmp.peakConv), cmp.trfShapeR, cmp.gfpR, cmp.rMapR);

    % c. Prediction r on the scalp, lab vs converted (Evander's cndtopoplot)
    if isequal({resRef.eeg.chanlocs.labels}, {conv.res.eeg.chanlocs.labels})
        rMaps = [resRef.rAllElec(:)'; conv.res.rAllElec(:)'];
        rMax = max(abs(rMaps(:)));
        cndtopoplot(rMaps, resRef.eeg.chanlocs, 'title', 'Prediction correlation', 'legend', 'r', ...
            'frameLabels', {sprintf('Lab: %s (mean r %.3f)', refLabel, resRef.rAll), ...
                            sprintf('Converted: %s (mean r %.3f)', convLabel, conv.res.rAll)}, ...
            'clim', [-rMax rMax]);
    end
end
