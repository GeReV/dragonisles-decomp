"""The known difference between a clean build and the released ISLE.EXE (scripts/lib/tpcmp/delta.py)."""
import sys
from pathlib import Path

import pytest

REPO = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(REPO / "scripts/lib"))
from tpcmp import delta  # noqa: E402

RELEASED = REPO / "orig/released/ISLE.EXE"


def test_round_trip_and_extent():
    raw = RELEASED.read_bytes()
    clean = delta.clean(raw)
    assert delta.release(clean) == raw
    assert len(raw) - len(clean) == 896
    assert [i for i in range(len(clean)) if clean[i] != raw[i]] == [0x16DB2]


def test_a_wrong_build_stays_wrong():
    """The delta is applied blindly to nothing but its own bytes: any other difference survives it."""
    raw = RELEASED.read_bytes()
    bad = bytearray(delta.clean(raw))
    bad[0x5000] ^= 1
    assert delta.release(bytes(bad)) != raw


def test_refuses_other_files():
    raw = RELEASED.read_bytes()
    with pytest.raises(ValueError):
        delta.clean(raw[:-1])
    with pytest.raises(ValueError):
        delta.release(raw)
    with pytest.raises(ValueError):
        delta.release(delta.clean(raw)[:-1])
