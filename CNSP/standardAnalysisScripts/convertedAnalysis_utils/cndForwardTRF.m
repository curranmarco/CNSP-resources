function res = cndForwardTRF(eeg, stim, opt)
%CNDFORWARDTRF  One subject through the CNSP forward-TRF steps.
%   Same steps and settings as CNSP2025_forwardTRF_example1.m (stimulus
%   downsampling, re-referencing, feature/condition selection, length
%   matching, mTRFcrossval over lambdas, mTRFtrain with the best lambda).
%   opt fields: stimIdx, condIdx, trials, tmin, tmax, lambdas, reRefType, downFs.
%   Two additions, both printed when used:
%     - opt.trials keeps only those trials (so two datasets can be compared
%       on the same runs; [] = all);
%     - if the stimulus has no condIdxs field (a CND made by hand without
%       it), all trials are treated as condition 1.

    if downFs_needed(stim, opt.downFs)
        stim = cndDownsample(stim,opt.downFs);
    end
    if ~isfield(stim,'condIdxs')
        fprintf('  Note: stim.condIdxs missing -> all trials set to condition 1.\n');
        stim.condIdxs = ones(1,size(stim.data,2));
    end

    eeg = cndReref(eeg,opt.reRefType);

    stimFeature = stim;
    stimFeature.data = stimFeature.data(opt.stimIdx,:);

    trials2keep = (stimFeature.condIdxs(:)' == opt.condIdx);
    if ~isempty(opt.trials)
        sel = false(size(trials2keep)); sel(opt.trials) = true;
        trials2keep = trials2keep & sel;
    end
    stimFeature.data = stimFeature.data(:,trials2keep);
    eeg.data = eeg.data(trials2keep);
    fprintf('  Trials used: %s\n', mat2str(find(trials2keep)));

    if eeg.fs ~= stimFeature.fs
        error('EEG and STIM have different sampling frequency (%g vs %g)', eeg.fs, stimFeature.fs);
    end
    if length(eeg.data) ~= length(stimFeature.data)
        error('EEG.data and STIM.data have different number of trials');
    end
    for tr = 1:length(stimFeature.data)
        envLen = size(stimFeature.data{tr},1);
        eegLen = size(eeg.data{tr},1);
        minLen = min(envLen,eegLen);
        stimFeature.data{tr} = double(stimFeature.data{tr}(1:minLen,:));
        eeg.data{tr} = double(eeg.data{tr}(1:minLen,:));
    end

    disp('  Running mTRFcrossval')
    [stats,~] = mTRFcrossval(stimFeature.data,eeg.data,eeg.fs,1,opt.tmin,opt.tmax,opt.lambdas,'verbose',0);
    [maxR,bestLambda] = max(squeeze(mean(mean(stats.r,1),3)));
    fprintf('  r = %.4f (best lambda = %g)\n', maxR, opt.lambdas(bestLambda));

    disp('  Running mTRFtrain')
    model = mTRFtrain(stimFeature.data,eeg.data,eeg.fs,1,opt.tmin,opt.tmax,opt.lambdas(bestLambda),'method','Tikhonov','verbose',0);

    res.model = model;
    res.rAll = maxR;
    res.rAllElec = squeeze(mean(stats.r(:,bestLambda,:),1));
    res.rAllElec = res.rAllElec(:);
    res.rTrials = squeeze(mean(stats.r(:,bestLambda,:),3));
    res.bestLambda = opt.lambdas(bestLambda);
    res.eeg.chanlocs = eeg.chanlocs;   % only what the plots need (not the EEG itself)
    res.eeg.fs = eeg.fs;
    res.nTrials = length(eeg.data);
end

function tf = downFs_needed(stim, downFs)
    tf = downFs < stim.fs;
end
