function eeg = cndPreprocess(eeg, freqBand, downFs)
%CNDPREPROCESS  One subject through the CNSP preprocessing steps.
%   Same steps, order and settings as CNSP2025_EEGpreprocessing.m:
%   low-pass -> downsample -> high-pass -> padding removal -> bad-channel
%   interpolation (removeBadChannels, thresholds 3 and 3).
%   Differences: the filters go through zeroPhaseFilter (falls back to
%   butter/filtfilt when the DSP System Toolbox is missing), and bad-channel
%   interpolation is skipped, with a note, when chanlocs has no electrode
%   positions (interpolation needs them).

    [~,bandpassFilterRange] = getFreqParams(freqBand);

    % Filtering - LPF
    if bandpassFilterRange(2) > 0
        eeg.data = cellfun(@(x) zeroPhaseFilter(x,eeg.fs,bandpassFilterRange(2),'low'),eeg.data,'UniformOutput',false);
        if isfield(eeg,'extChan')
            for extIdx = 1:length(eeg.extChan)
                eeg.extChan{extIdx}.data = cellfun(@(x) zeroPhaseFilter(x,eeg.fs,bandpassFilterRange(2),'low'),eeg.extChan{extIdx}.data,'UniformOutput',false);
            end
        end
        eeg = cndNewOp(eeg,'LPF');
    end

    % Downsampling EEG and external channels
    eeg = cndDownsample(eeg,downFs);
    eeg = cndNewOp(eeg,'downsample');

    % Filtering - HPF
    if bandpassFilterRange(1) > 0
        eeg.data = cellfun(@(x) zeroPhaseFilter(x,eeg.fs,bandpassFilterRange(1),'high'),eeg.data,'UniformOutput',false);
        if isfield(eeg,'extChan')
            for extIdx = 1:length(eeg.extChan)
                eeg.extChan{extIdx}.data = cellfun(@(x) zeroPhaseFilter(x,eeg.fs,bandpassFilterRange(1),'high'),eeg.extChan{extIdx}.data,'UniformOutput',false);
            end
        end
        eeg = cndNewOp(eeg,'HPF');
    end

    % Removing initial padding (dataset specific)
    if isfield(eeg,'paddingStartSample')
        for tr = 1:length(eeg.data)
            eeg.data{tr} = eeg.data{tr}((1+eeg.paddingStartSample):end,:);
            if isfield(eeg,'extChan')
                for extIdx = 1:length(eeg.extChan)
                    eeg.extChan{extIdx}.data{tr} = eeg.extChan{extIdx}.data{tr}((1+eeg.paddingStartSample):end,:);
                end
            end
        end
        eeg = cndNewOp(eeg,'PaddingRemoval');
    end

    % Replacing bad channels (needs electrode positions)
    hasPositions = isfield(eeg,'chanlocs') && isfield(eeg.chanlocs,'theta') && ...
        all(arrayfun(@(c) ~isempty(c.theta), eeg.chanlocs));
    if isfield(eeg,'chanlocs') && ~hasPositions
        fprintf(['  Note: no electrode positions in chanlocs, so bad channels are not interpolated.\n' ...
                 '        Convert again with a montage (bids2cnd.py: montage = ...) to add them.\n']);
    end
    if hasPositions
        for tr = 1:length(eeg.data)
            eeg.data{tr} = removeBadChannels(eeg.data{tr}, eeg.chanlocs, [], 3, 3);
        end
        eeg = cndNewOp(eeg,'BadChannelInterp');
    end
end
