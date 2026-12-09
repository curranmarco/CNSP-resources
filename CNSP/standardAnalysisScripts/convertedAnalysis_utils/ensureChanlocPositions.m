function [chanlocs, filled] = ensureChanlocPositions(chanlocs, refChanlocsFile)
%ENSURECHANLOCPOSITIONS  Fill missing electrode positions from a reference file.
%   Converted BIDS datasets without electrodes.tsv (e.g. ds004408) give a CND
%   chanlocs with labels only. CNSP needs positions for bad-channel
%   interpolation (removeBadChannels) and for topoplots. When the cap is the
%   same (BioSemi 128, labels A1..D32), the positions are copied from the
%   reference chanlocs by matching labels. Nothing is changed if positions
%   are already there.
    filled = false;
    if isfield(chanlocs,'theta') && ~isempty(chanlocs(1).theta)
        return
    end
    ref = load(refChanlocsFile);
    ref = ref.chanlocs;
    refLabels = {ref.labels};
    newLocs = ref([]);
    for ch = 1:length(chanlocs)
        idx = find(strcmpi(refLabels, strtrim(chanlocs(ch).labels)), 1);
        if isempty(idx)
            error('Channel %s not found in %s: positions cannot be filled.', chanlocs(ch).labels, refChanlocsFile);
        end
        newLocs(ch) = ref(idx);
    end
    chanlocs = newLocs;
    filled = true;
end
