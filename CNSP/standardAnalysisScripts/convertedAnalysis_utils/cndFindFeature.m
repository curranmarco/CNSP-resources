function idx = cndFindFeature(stim, pattern)
%CNDFINDFEATURE  Index of the first stimulus feature whose name contains pattern.
    names = stim.names;
    if ischar(names), names = cellstr(names); end
    idx = find(~cellfun(@isempty, regexpi(names, pattern, 'once')), 1);
    if isempty(idx)
        error('No stimulus feature matching "%s". Features: %s', pattern, strjoin(names, ', '));
    end
end
