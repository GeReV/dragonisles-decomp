"""The known difference between a clean Turbo Pascal build of Dragon Isles and the released ISLE.EXE.

It is in exactly two places:
  1. file offset 0x16db2: the runtime's notice reads "Portions copyright (c)", where Turbo Pascal 6.0 links "Portions
     Copyright (c)". SETUP.EXE of the same release has the same small letter, so it probably comes from the authors' own
     copy of the runtime library rather than from a change to the finished file; that copy is not known to survive.
  2. 896 bytes follow the load image (0x1ab70 to the end), all spaces but for the runs below. DOS never loads them, and
     SETUP.EXE has no such bytes: the letter (file offset 0xc72) is all. Among them are Windows file times (64-bit counts
     of 100 ns since 1601) at 0x1ab76, 0x1ab7e, 0x1abc1 and 0x1abc9, all of 12 and 13 July 2002, and at 0x1add7
     the size of the file without them, 0x1ab70. So a Windows program added them, in July 2002 or later; which one, and
     what the other bytes mean, is not known.
clean() removes the two and release() adds them. Both refuse a file that does not have the expected bytes.
"""
import hashlib

NOTICE = 0x16DB2
IMAGE_END = 0x1AB70
SETUP_NOTICE = 0xC72
SETUP_SIZE = 5392
RELEASED_SHA256 = "c556cfd533f3e42047d68c312c71c992dae34d846376b6d34038c17c4bd3dbe6"

_RUNS = {   # offset in the trailer: bytes
    0x000: (
        "2000d48ab8010038d533ef29c20100709577662ac201001e76da29000000ec648802ec4a3405132e47682a07"
        "eac7e95f657c8c81027ac042be1ffb488a9991d72be0316065af95ffffffff2000682ac20180cd023bef29c2"
        "0100709577682ac20100e83d476df91e456dcb7192cfbbc711"),
    0x155: (
        "2020202020202020202020202020206be616477f88719984"),
    0x254: (
        "2020202020202020202020202020202900000070ab01000200"),
    0x35d: (
        "20202020202020202020202020202074a454102297"),
}


def _trailer() -> bytes:
    b = bytearray(b" " * 896)
    for off, h in _RUNS.items():
        r = bytes.fromhex(h)
        b[off:off + len(r)] = r
    return bytes(b)


def clean(raw: bytes) -> bytes:
    """The released file without the delta: what the compiler wrote."""
    if hashlib.sha256(raw).hexdigest() != RELEASED_SHA256:
        raise ValueError("not the released ISLE.EXE (sha256 differs)")
    return raw[:NOTICE] + b"C" + raw[NOTICE + 1:IMAGE_END]


def known_clean(raw: bytes) -> bytes:
    """clean() for the released file; any other file as it is."""
    return clean(raw) if hashlib.sha256(raw).hexdigest() == RELEASED_SHA256 else raw


def release(raw: bytes) -> bytes:
    """A clean build of ISLE.EXE or SETUP.EXE (told apart by size) with the difference applied."""
    if len(raw) == IMAGE_END:
        at, tail = NOTICE, _trailer()
    elif len(raw) == SETUP_SIZE:
        at, tail = SETUP_NOTICE, b""
    else:
        raise ValueError(f"not a clean build: {len(raw)} bytes (ISLE.EXE has {IMAGE_END}, SETUP.EXE {SETUP_SIZE})")
    if raw[at:at + 1] != b"C":
        raise ValueError(f"not a clean build: byte {at:#x} is {raw[at:at + 1]!r}, not the C of Copyright")
    return raw[:at] + b"c" + raw[at + 1:] + tail
