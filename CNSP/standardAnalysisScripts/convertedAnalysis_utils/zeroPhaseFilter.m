function x = zeroPhaseFilter(x, fs, fc, type)
%ZEROPHASEFILTER  Zero-phase filter used by the CNSP preprocessing script.
%   x = zeroPhaseFilter(x, fs, fc, 'low')   low-pass at fc Hz
%   x = zeroPhaseFilter(x, fs, fc, 'high')  high-pass at fc Hz
%
%   Uses CNSP's own getLPFilt/getHPFilt + filtfilthd (4th-order Butterworth,
%   as in CNSP2025_EEGpreprocessing.m). Those need MATLAB's DSP System
%   Toolbox (fdesign). If it is not installed, the same 4th-order
%   Butterworth is built with butter/filtfilt instead, and a note is printed
%   once. x is time x channels.

    persistent useFallback
    if isempty(useFallback)
        useFallback = ~(exist('fdesign','file') || exist('fdesign','class') || exist('fdesign','builtin'));
        if useFallback
            fprintf('Note: fdesign (DSP System Toolbox) not found; using butter/filtfilt (same 4th-order Butterworth).\n');
            if exist('OCTAVE_VERSION','builtin'), pkg load signal; end
        end
    end

    if ~useFallback
        if strcmp(type,'low'), hd = getLPFilt(fs,fc); else, hd = getHPFilt(fs,fc); end
        x = filtfilthd(hd,x);
    else
        [b,a] = butter(4, fc/(fs/2), type);
        x = filtfilt(b,a,double(x));
    end
end
