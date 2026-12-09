function eeg = cnspPreprocessCND(eeg, freqBand, downFs)
%CNSPPREPROCESSCND  One subject through the CNSP preprocessing steps.
%   Same steps, order and settings as CNSP2025_EEGpreprocessing.m:
%   low-pass -> downsample -> high-pass -> padding removal -> bad-channel
%   interpolation (removeBadChannels, thresholds 3 and 3).
%   Only difference: the filters go through cnspFilter (falls back to
%   butter/filtfilt when the DSP System Toolbox is missing).

    [~,bandpassFilterRange] = getFreqParams(freqBand);

    % Filtering - LPF
    if bandpassFilterRange(2) > 0
        eeg.data = cellfun(@(x) cnspFilter(x,eeg.fs,bandpassFilterRange(2),'low'),eeg.data,'UniformOutput',false);
        if isfield(eeg,'extChan')
            for extIdx = 1:length(eeg.extChan)
                eeg.extChan{extIdx}.data = cellfun(@(x) cnspFilter(x,eeg.fs,bandpassFilterRange(2),'low'),eeg.extChan{extIdx}.data,'UniformOutput',false);
            end
        end
        eeg = cndNewOp(eeg,'LPF');
    end

    % Downsampling EEG and external channels
    eeg = cndDownsample(eeg,downFs);
    eeg = cndNewOp(eeg,'downsample');

    % Filtering - HPF
    if bandpassFilterRange(1) > 0
        eeg.data = cellfun(@(x) cnspFilter(x,eeg.fs,bandpassFilterRange(1),'high'),eeg.data,'UniformOutput',false);
        if isfield(eeg,'extChan')
            for extIdx = 1:length(eeg.extChan)
                eeg.extChan{extIdx}.data = cellfun(@(x) cnspFilter(x,eeg.fs,bandpassFilterRange(1),'high'),eeg.extChan{extIdx}.data,'UniformOutput',false);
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

    % Replacing bad channels
    if isfield(eeg,'chanlocs')
        for tr = 1:length(eeg.data)
            eeg.data{tr} = removeBadChannels(eeg.data{tr}, eeg.chanlocs, [], 3, 3);
        end
        eeg = cndNewOp(eeg,'BadChannelInterp');
    end
end
