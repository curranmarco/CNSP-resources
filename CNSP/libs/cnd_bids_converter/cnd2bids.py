# ruff: noqa: E402, E501
"""CND -> BIDS: write a CNSP dataset as a BIDS EEG dataset (e.g. to share it).

Edit the settings below, then run from this folder (CNSP/libs/cnd_bids_converter):

    uv run --extra bids python cnd2bids.py

Each subject is read back after writing and compared with the CND
(verify = True), so you know nothing was lost. Check the result with the
BIDS validator too: https://bids-standard.github.io/bids-validator/

The defaults write subject 10 of the lab's LalorNatSpeech dataset.
"""

# ---------------------------------------------------------------------------
# Settings
# ---------------------------------------------------------------------------
# fmt: off
datasetName = "LalorNatSpeech"  # folder in CNSP/datasets/ (the CND is in <datasetName>/dataCND/)
subjects    = [10]          # CND subject numbers (as in dataSub<N>.mat), or "all"
task        = "natspeech"   # BIDS task label to give the recordings
bidsFolder  = None          # where to write; None = CNSP/datasets/<datasetName>/bids/
lineFreq    = 50            # mains frequency where the data were recorded (50 Europe, 60 US)
verify      = True          # read the BIDS back and compare it with the CND

# Only when the CND files do not carry this information. Use None otherwise.
neuralUnit  = "uV"          # unit of eeg.data, when the file has no dataUnit field (ask the data owner)
externalUnit = None         # unit of eeg.extChan (e.g. mastoids), to include them in BIDS
coordinateScale = 0.095     # metres per chanlocs unit, to write electrode positions (0.095 for a unit sphere)
# fmt: on

# ---------------------------------------------------------------------------
# No changes needed below this line
# ---------------------------------------------------------------------------
import sys
import warnings
from pathlib import Path

HERE = Path(__file__).resolve().parent
DATASETS = HERE.parent.parent / "datasets"


def main() -> int:
    import mne

    from cnd_mne.bids import compare_cnd, read_cnd_bids, write_cnd_bids
    from cnd_mne.io import read_cnd

    mne.set_log_level("ERROR")
    # MNE-BIDS reports every routine step (format conversion, 32-bit floats,
    # ...) as a warning; the round-trip check below is what tells you the
    # result is right.
    warnings.simplefilter("ignore")

    cnd = DATASETS / datasetName / "dataCND"
    bids = (
        Path(bidsFolder).expanduser() if bidsFolder else DATASETS / datasetName / "bids"
    )
    numbers = (
        sorted(p.stem.removeprefix("dataSub") for p in cnd.glob("dataSub*.mat"))
        if subjects == "all"
        else [str(s) for s in subjects]
    )
    if not numbers:
        sys.exit(f"No dataSub*.mat in {cnd}")
    print(f"Writing {len(numbers)} subject(s) of {cnd} -> {bids}")
    failed = []
    for number in numbers:
        recording = read_cnd(cnd, subject=number)
        export = write_cnd_bids(
            recording,
            bids,
            subject=number,
            task=task,
            neural_unit=neuralUnit,
            external_unit=externalUnit,
            montage="eeglab" if coordinateScale else "none",
            coordinate_scale_to_meters=coordinateScale,
            line_freq=lineFreq,
            dataset_name=datasetName,
            overwrite=True,
        )
        line = f"  sub-{number}: {len(export.neural_paths)} runs"
        if verify:
            restored = read_cnd_bids(
                bids,
                subject=number,
                task=task,
                output_unit=recording.neural.data_unit if recording.neural else None,
            )
            check = compare_cnd(recording, restored)
            line += ", round trip " + ("passed" if check["passed"] else "FAILED")
            if not check["passed"]:
                failed.append(number)
                bad = [k for k, v in check.items() if v is False]
                line += f" ({', '.join(bad)})"
        print(line)
    print(f"\nDone: {bids}")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
