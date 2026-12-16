# ruff: noqa: E402, E501
"""BIDS -> CND: download a BIDS EEG dataset (optional) and convert it for CNSP.

Edit the settings below, then run from this folder (CNSP/libs/cnd_bids_converter):

    uv run --extra bids --extra download python bids2cnd.py

The CND files go to CNSP/datasets/<datasetName>/dataCND/, ready for
CNSP/standardAnalysisScripts/CNSP2025_convertedDataAnalysis.m (set the same
datasetName there). Running it again adds subjects to the same dataset.

The defaults convert OpenNeuro ds004408 (natural speech, audiobook) sub-004,
runs 1-2: the example dataset that ships with this repository.
"""

# ---------------------------------------------------------------------------
# Settings
# ---------------------------------------------------------------------------
# fmt: off
datasetName = "ds004408"  # folder in CNSP/datasets/ for the CND files
openneuroID = "ds004408"  # OpenNeuro dataset to download, or None to use bidsFolder as it is
bidsFolder  = None        # where the BIDS dataset is (or goes); None = CNSP/datasets/<datasetName>/bids/
subjects    = ["004"]     # BIDS subject labels (as in sub-<label>), or "all"
task        = "listening" # BIDS task label (as in _task-<label>_ in the file names)
runs        = [1, 2]      # runs to download, or "all" (every run in bidsFolder is converted)
session     = None        # BIDS session label, if the dataset has sessions

# Only for datasets stored incorrectly or incompletely (see README, "Problems in
# datasets"). The converter warns when one of these is needed. Use None otherwise.
audio       = "stimuli/audio{run:02d}.wav"  # audio of each run, when events.tsv has no stim_file column
montage     = "biosemi128"  # electrode positions from a standard cap, when there is no electrodes.tsv
storedUnit  = "uV"          # real unit of the EEG values, when the dataset declares the wrong one
# fmt: on

# ---------------------------------------------------------------------------
# No changes needed below this line
# ---------------------------------------------------------------------------
import dataclasses
import re
import sys
import warnings
from pathlib import Path

import numpy as np

HERE = Path(__file__).resolve().parent
DATASETS = HERE.parent.parent / "datasets"


def main() -> int:
    bids = (
        Path(bidsFolder).expanduser() if bidsFolder else DATASETS / datasetName / "bids"
    )
    cnd = DATASETS / datasetName / "dataCND"
    if openneuroID:
        download(bids)
    labels = subject_labels(bids)
    print(f"Converting {len(labels)} subject(s) of {bids} -> {cnd}")

    import mne

    from cnd_mne.bids import bids_to_cnd
    from cnd_mne.io import read_cnd_stimulus, write_cnd

    mne.set_log_level("ERROR")

    cnd.mkdir(parents=True, exist_ok=True)
    stimuli: dict[str, object] = {}
    for label in labels:
        print(f"\nsub-{label}")
        with warnings.catch_warnings(record=True) as caught:
            warnings.simplefilter("always")
            recording = bids_to_cnd(
                bids,
                subject=label,
                task=task,
                session=session,
                audio=audio,
                montage=montage,
                stored_unit=storedUnit,
            )
        for warning in caught:  # the converter's own warnings (not MNE's)
            if "cnd_mne" in str(warning.filename):
                print(f"  WARNING: {warning.message}")
        stimuli[label] = recording.stimulus
        paths = write_cnd(
            dataclasses.replace(recording, stimulus=None),
            cnd,
            subject=label,
            overwrite=True,
        )
        describe(recording, paths.neural)

    # CND keeps one dataStim.mat shared by every subject. That is only right
    # when every subject had the same stimuli in the same trial order;
    # otherwise each subject gets its own dataStim<N>.mat (also valid CND).
    shared = cnd / "dataStim.mat"
    reference = (
        read_cnd_stimulus(shared) if shared.exists() else next(iter(stimuli.values()))
    )
    if reference is None:
        print(
            "\nNo stimulus features (no audio and no events): only dataSub*.mat written."
        )
    elif all(same_stimulus(reference, s) for s in stimuli.values()):
        write_stimulus(stimuli[labels[0]], cnd, "dataStim.mat")
        print(f"\nAll subjects had the same stimuli: {shared}")
    else:
        print(
            "\nSubjects had different stimuli or trial orders: writing one "
            "dataStim<N>.mat per subject instead of a shared dataStim.mat."
        )
        if shared.exists():
            old = read_cnd_stimulus(shared)
            for path in cnd.glob("dataSub*.mat"):
                number = path.stem.removeprefix("dataSub")
                if number not in {cnd_number(label) for label in labels}:
                    write_stimulus(old, cnd, f"dataStim{number}.mat")
            shared.unlink()
        for label, stimulus in stimuli.items():
            if stimulus is not None:
                write_stimulus(stimulus, cnd, f"dataStim{cnd_number(label)}.mat")
    print(f"\nDone. In MATLAB set datasetName = '{datasetName}'.")
    return 0


def download(bids: Path) -> None:
    """Download the subjects (and runs) from OpenNeuro, skipping files already there."""
    import openneuro

    include = ["/*.json", "/*.tsv"]  # top-level sidecars that apply to every subject
    for label in [] if subjects == "all" else subjects:
        sub = f"sub-{str(label).removeprefix('sub-')}"
        if runs == "all":
            include.append(sub)
        else:  # run-01 or run-1, whichever the dataset uses
            include += [f"{sub}/**/*run-{run:02d}_*" for run in runs]
            include += [f"{sub}/**/*run-{run}_*" for run in runs]
    if audio:
        if runs == "all" or "{run" not in audio:
            include.append(audio.split("/")[0])
        else:
            for run in runs:
                wav = audio.format(run=run, subject="", task=task)
                include += [wav, str(Path(wav).with_suffix(".TextGrid"))]
    include = list(dict.fromkeys(include))
    print(f"Downloading {openneuroID} from OpenNeuro into {bids}")
    while True:
        try:
            openneuro.download(
                dataset=openneuroID,
                target_dir=bids,
                include=None if subjects == "all" and runs == "all" else include,
            )
            return
        except RuntimeError as error:
            # A pattern that matches no file (e.g. run-1 when the dataset says
            # run-01, or no TextGrid next to the audio) is dropped and the
            # download tried again.
            missing = re.search(
                r"Could not find path in the dataset:\n- (.+)", str(error)
            )
            if not missing or missing.group(1) not in include:
                raise
            include.remove(missing.group(1))


def subject_labels(bids: Path) -> list[str]:
    if subjects == "all":
        found = sorted(
            p.name.removeprefix("sub-") for p in bids.glob("sub-*") if p.is_dir()
        )
        if not found:
            sys.exit(f"No sub-* folders in {bids}")
        return found
    return [str(label).removeprefix("sub-") for label in subjects]


def same_stimulus(a, b) -> bool:
    if a is None or b is None:
        return a is b
    if tuple(a.names) != tuple(b.names) or a.n_trials != b.n_trials:
        return False
    if a.stimulus_indices is not None and b.stimulus_indices is not None:
        if [int(x) for x in np.ravel(a.stimulus_indices)] != [
            int(x) for x in np.ravel(b.stimulus_indices)
        ]:
            return False
    return all(
        np.array_equal(np.ravel(x), np.ravel(y))
        for fa, fb in zip(a.features, b.features, strict=True)
        for x, y in zip(fa, fb, strict=True)
    )


def write_stimulus(stimulus, folder: Path, filename: str) -> None:
    from cnd_mne.io import write_cnd
    from cnd_mne.model import CNDRecording

    write_cnd(
        CNDRecording(neural=None, stimulus=stimulus),
        folder,
        stimulus_filename=filename,
        overwrite=True,
    )


def cnd_number(label: str) -> str:
    return str(int(label)) if label.isdigit() else label


def describe(recording, neural_path) -> None:
    neural = recording.neural
    locations = neural.channel_locations or ()
    positions = bool(locations) and all("X" in loc for loc in locations)
    stim = recording.stimulus
    print(
        f"  {Path(neural_path).name}: {neural.n_trials} trials, {neural.n_channels} channels "
        f"at {neural.sfreq:g} Hz, unit {neural.data_unit}, "
        f"electrode positions: {'yes' if positions else 'no'}"
    )
    if stim is not None:
        print(f"  stimulus features: {', '.join(stim.names)} at {stim.sfreq:g} Hz")


if __name__ == "__main__":
    sys.exit(main())
