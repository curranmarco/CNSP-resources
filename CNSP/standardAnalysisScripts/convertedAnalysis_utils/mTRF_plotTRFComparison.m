function cmp = mTRF_plotTRFComparison(resLab, resConv, resRef, labelLab, labelConv, figTitleStr, outFile)
%MTRF_PLOTTRFCOMPARISON  Side-by-side figure: lab TRF vs TRF from a converted CND.
%   resLab, resConv : outputs of cndForwardTRF (same runs, same settings)
%   resRef          : optional extra lab result drawn in grey (e.g. all trials), or []
%   Returns cmp with the numbers printed in the summary.
%
%   Panels: GFP overlay | TRF at A1 (~Cz) and C21 (~Fz) |
%           prediction-r maps (lab, converted) | TRF maps at the lab GFP peak.
%   TRF weights are normalised as in mTRFmodelAvg(models,1) (divided by
%   their standard deviation), so datasets stored in different units can be
%   compared. Scalp maps of both use the lab's electrode positions when the
%   channel labels are identical.

    chanlocs = resLab.eeg.chanlocs;
    labels = {chanlocs.labels};
    % Scalp maps: both drawn on the lab's electrode positions when the labels
    % match (positions that went through BIDS come back slightly rescaled,
    % which changes the head outline topoplot draws, not the values).
    convChanlocs = resConv.eeg.chanlocs;
    if isequal(labels, {convChanlocs.labels}), convChanlocs = chanlocs; end
    tLags = resLab.model.t(:);
    tmin = tLags(1); tmax = tLags(end);
    normW = @(m) squeeze(m.w)/std(m.w(:));
    gfp   = @(W) std(W,0,2);
    Wlab = normW(resLab.model); Wconv = normW(resConv.model);
    gLab = gfp(Wlab); gConv = gfp(Wconv);

    inWin = tLags >= 0 & tLags <= 400;
    cmp.trfShapeR = pearsonR(reshape(Wlab(inWin,:),[],1), reshape(Wconv(inWin,:),[],1));
    cmp.gfpR      = pearsonR(gLab(inWin), gConv(inWin));
    cmp.rMapR     = pearsonR(resLab.rAllElec, resConv.rAllElec);
    pkWin = find(tLags >= 50 & tLags <= 300);
    [~,i1] = max(gLab(pkWin));  cmp.peakLab  = tLags(pkWin(i1));
    [~,i2] = max(gConv(pkWin)); cmp.peakConv = tLags(pkWin(i2));
    cmp.rLab = resLab.rAll; cmp.rConv = resConv.rAll;
    cmp.lambdaLab = resLab.bestLambda; cmp.lambdaConv = resConv.bestLambda;

    fig = figure('Name',figTitleStr,'Color','w','Position',[50 50 1300 750]);

    subplot(2,4,[1 2]); hold on
    plot(tLags, gLab,  'k',   'LineWidth', 2);
    plot(tLags, gConv, 'r--', 'LineWidth', 2);
    leg = {labelLab, labelConv};
    if ~isempty(resRef)
        plot(tLags, gfp(normW(resRef.model)), 'Color',[0.6 0.6 0.6], 'LineWidth', 1.5);
        leg{end+1} = sprintf('Lab, all %d trials', resRef.nTrials);
    end
    xlim([tmin+50, tmax-50]); xlabel('Time-latency (ms)'); ylabel('GFP (normalised)');
    title(sprintf('TRF Global Field Power (lab vs converted, 0-400 ms: r = %.2f)', cmp.gfpR));
    legend(leg,'Location','northeast','Interpreter','none'); grid on; box on

    subplot(2,4,[3 4]); hold on
    showChans = {'A1','C21'};          % ~Cz and ~Fz on the BioSemi 128 cap
    cols = {[0 0 0],[0.2 0.4 0.9]};
    leg = {};
    for c = 1:length(showChans)
        ch = find(strcmp(labels, showChans{c}), 1);
        if isempty(ch), continue, end
        plot(tLags, Wlab(:,ch),  '-',  'Color', cols{c}, 'LineWidth', 2);
        plot(tLags, Wconv(:,ch), '--', 'Color', cols{c}, 'LineWidth', 2);
        leg = [leg, {sprintf('%s lab',showChans{c}), sprintf('%s converted',showChans{c})}]; %#ok<AGROW>
    end
    plot([tmin tmax],[0 0],'k:');
    xlim([tmin+50, tmax-50]); xlabel('Time-latency (ms)'); ylabel('Magnitude (a.u.)');
    title(sprintf('TRF at A1 (~Cz) and C21 (~Fz); shape r, all channels 0-400 ms = %.2f', cmp.trfShapeR));
    legend(leg,'Location','northeast'); grid on; box on

    rMax = max(abs([resLab.rAllElec(:); resConv.rAllElec(:)]));
    subplot(2,4,5); topoplot(resLab.rAllElec, chanlocs, 'electrodes','off'); caxis([-rMax rMax]); colorbar
    title(sprintf('Lab: prediction r (mean %.3f)', resLab.rAll));
    subplot(2,4,6); topoplot(resConv.rAllElec, convChanlocs, 'electrodes','off'); caxis([-rMax rMax]); colorbar
    title(sprintf('Converted: prediction r (mean %.3f)', resConv.rAll));

    [~,lagIdx] = min(abs(tLags - cmp.peakLab));
    wMax = max(abs([Wlab(lagIdx,:), Wconv(lagIdx,:)]));
    subplot(2,4,7); topoplot(Wlab(lagIdx,:),  chanlocs, 'electrodes','off'); caxis([-wMax wMax]); colorbar
    title(sprintf('Lab: TRF at %d ms', round(tLags(lagIdx))));
    subplot(2,4,8); topoplot(Wconv(lagIdx,:), convChanlocs, 'electrodes','off'); caxis([-wMax wMax]); colorbar
    title(sprintf('Converted: TRF at %d ms', round(tLags(lagIdx))));

    figTitle(figTitleStr);
    if ~isempty(outFile)
        savefig(fig,[outFile,'.fig']);
        print(fig,[outFile,'.png'],'-dpng','-r150');
    end
end
