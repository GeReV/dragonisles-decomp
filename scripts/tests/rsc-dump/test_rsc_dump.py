"""Tests for scripts/rsc-dump: every byte of every data file is accounted for, and the positions and counts in
ISLE.EXE agree with the files. Every test runs the real tool on the real files, or on a copy changed in one place."""
from __future__ import annotations

import csv
import json
import re
import shutil
import struct
import subprocess
import time
import zlib
from pathlib import Path

import pytest

REPO = Path(__file__).resolve().parents[3]
TOOL = REPO / "scripts" / "rsc-dump"
RELEASED = REPO / "orig" / "released"
REPACK = REPO / "orig"
IMHEX = REPO / "imhex"
FILES = ["IMAGES.RSC", "IMAGE2.RSC", "EARTH.RSC", "TERA.RSC", "GSMALL.FNT", "MUSIC.MBK", "SETUP.DAT"]
EXTRA = ["SCORE.DAT", "SLOT1.SAV", "SLOT2.SAV", "SLOT3.SAV", "SLOT4.SAV", "SLOT5.SAV"]
HEADER = 0x1820
DGROUP = HEADER + 0x16900


def run(*args: str) -> subprocess.CompletedProcess[str]:
    return subprocess.run([str(TOOL), *args], capture_output=True, text=True, timeout=120)


def code(seg: int, off: int) -> int:
    """File offset of a load-time address."""
    return HEADER + (seg - 0x1000) * 16 + off


@pytest.fixture()
def copy(tmp_path: Path) -> Path:
    d = tmp_path / "orig"
    d.mkdir()
    for name in [*FILES, "ISLE.EXE"]:
        shutil.copyfile(RELEASED / name, d / name)
    for name in EXTRA:
        if (REPACK / name).exists():
            shutil.copyfile(REPACK / name, d / name)
    return d


def check(d: Path) -> subprocess.CompletedProcess[str]:
    return run("--check", "--orig", str(d), "--repack", str(d))


def need(d: Path, name: str) -> Path:
    p = d / name
    if not p.exists():
        pytest.skip(f"{name} is only in the repack, which is not here")
    return p


def poke(p: Path, off: int, value: int) -> None:
    b = bytearray(p.read_bytes())
    assert b[off] != value, "the mutation must change the byte"
    b[off] = value
    p.write_bytes(bytes(b))


def assert_fails(r: subprocess.CompletedProcess[str], word: str) -> None:
    assert r.returncode == 1, r.stdout + r.stderr
    assert "FAILED" in r.stderr and word in r.stderr, r.stderr
    assert "Traceback" not in r.stderr, r.stderr


# ---------------------------------------------------------------- the files as they are


def test_check_covers_every_file_to_its_end() -> None:
    r = run("--check")
    assert r.returncode == 0, r.stdout + r.stderr
    cover = {line.split()[1]: line for line in r.stdout.splitlines() if line.startswith("COVER ")}
    present = [n for n in EXTRA if (REPACK / n).exists()]
    assert sorted(cover) == sorted(FILES + present)
    for name, line in cover.items():
        folder = RELEASED if name in FILES else REPACK
        size = (folder / name).stat().st_size
        assert f"size={size} end={size} gaps=0 overlaps=0" in line, line
    assert "EXE OK" in r.stdout


def test_unchanged_copy_passes(copy: Path) -> None:
    r = check(copy)
    assert r.returncode == 0, r.stdout + r.stderr


def test_missing_repack_files_are_skipped(copy: Path) -> None:
    for name in EXTRA:
        (copy / name).unlink(missing_ok=True)
    r = check(copy)
    assert r.returncode == 0, r.stdout + r.stderr
    for name in EXTRA:
        assert f"SKIP {name}" in r.stdout


def test_missing_release_file_fails(copy: Path) -> None:
    (copy / "TERA.RSC").unlink()
    assert_fails(check(copy), "TERA.RSC")


# ---------------------------------------------------------------- mutations


@pytest.mark.parametrize("name", FILES + EXTRA)
def test_truncated_file_fails(copy: Path, name: str) -> None:
    p = need(copy, name)
    p.write_bytes(p.read_bytes()[:-1])
    assert_fails(check(copy), name)


@pytest.mark.parametrize("name", FILES + EXTRA)
def test_extra_byte_fails(copy: Path, name: str) -> None:
    p = need(copy, name)
    p.write_bytes(p.read_bytes() + b"\0")
    assert_fails(check(copy), name)


@pytest.mark.parametrize(("name", "off", "delta"), [
    ("IMAGES.RSC", 2, 4),       # width of the first image
    ("IMAGES.RSC", 4, 1),       # its height
    ("IMAGE2.RSC", 0x358E + 2, 4),   # width in the first image of the new-game group
    ("IMAGE2.RSC", 0xE10C + 4, 1),   # height in the first image of the play group
    ("EARTH.RSC", 0, 1),        # width of island 1
    ("EARTH.RSC", 0xD3A + 2, 1),     # height of island 2
    ("EARTH.RSC", 4 + 50 * 50, 1),   # number of objects of island 1
    ("TERA.RSC", 0, 1),         # number of tiles
    ("GSMALL.FNT", 0, 4),       # width of a character
    ("GSMALL.FNT", 2, 1),       # its height
    ("MUSIC.MBK", 0, 1),        # number of tracks
    ("MUSIC.MBK", 1, 5),        # length of track 0
    ("SLOT1.SAV", 23, 1),       # number of objects
    ("SLOT1.SAV", 21, 0x40),    # island
])
def test_changed_header_byte_fails(copy: Path, name: str, off: int, delta: int) -> None:
    p = need(copy, name)
    poke(p, off, (p.read_bytes()[off] + delta) & 0xFF)
    assert_fails(check(copy), name)


@pytest.mark.parametrize(("addr", "word"), [
    (code(0x1000, 0xC1D4), "IMAGES.RSC"),    # last image of images.rsc
    (code(0x1000, 0xC1F0), "IMAGE2.RSC"),    # last image loaded at the start from image2.rsc
    (code(0x1000, 0xB857), "IMAGE2.RSC"),    # position of the new-game group
    (code(0x1000, 0xBC05), "IMAGE2.RSC"),    # position of the play group
    (code(0x1000, 0xBD01), "IMAGE2.RSC"),    # number of images of the title group
    (DGROUP + 0x99E + 4 * 3, "EARTH.RSC"),   # start of island 4
    (code(0x1000, 0xB845 - 5), None),        # not an operand of a loader: must not matter
    (code(0x1000, 0x5446 - 7), "1000:5446"),    # size of a block of the saved game
    (code(0x1F50, 0x24AE + 1), "1f50:24ae"),    # a read call that no longer is one
])
def test_changed_exe_byte(copy: Path, addr: int, word: str | None) -> None:
    exe = copy / "ISLE.EXE"
    poke(exe, addr, (exe.read_bytes()[addr] + 1) & 0xFF)
    r = check(copy)
    if word is None:
        assert r.returncode == 0, r.stdout + r.stderr
    else:
        assert_fails(r, word)


def test_song_without_end_event_fails(copy: Path) -> None:
    p = copy / "MUSIC.MBK"
    b = p.read_bytes()
    n = struct.unpack_from("<H", b, 1)[0]
    poke(p, 3 + n - 5 + 2, 0x10)
    assert_fails(check(copy), "MUSIC.MBK")


# ---------------------------------------------------------------- command line


def test_help_and_usage() -> None:
    r = run("--help")
    assert r.returncode == 0 and "--check" in r.stdout and r.stderr == ""
    for args in ([], ["--check", "x"], ["--nonsense"]):
        r = run(*args)
        assert r.returncode == 2, args
        assert "usage" in r.stderr and r.stdout == ""


# ---------------------------------------------------------------- the dump


@pytest.fixture(scope="module")
def dump(tmp_path_factory: pytest.TempPathFactory) -> Path:
    out = tmp_path_factory.mktemp("dump")
    start = time.monotonic()
    r = run(str(out))
    assert r.returncode == 0, r.stdout + r.stderr
    assert time.monotonic() - start < 60
    return out


def read_png(p: Path) -> tuple[int, int, list[bytes], list[tuple[int, int, int]]]:
    """An 8-bit palette PNG with filter 0 in every row: width, height, rows, palette."""
    b = p.read_bytes()
    assert b[:8] == b"\x89PNG\r\n\x1a\n"
    pos, chunks = 8, {}
    while pos < len(b):
        n, tag = struct.unpack_from(">I4s", b, pos)
        body = b[pos + 8:pos + 8 + n]
        assert struct.unpack_from(">I", b, pos + 8 + n)[0] == zlib.crc32(tag + body)
        chunks[tag] = body
        pos += 12 + n
    w, h, depth, kind = struct.unpack_from(">IIBB", chunks[b"IHDR"])
    assert (depth, kind) == (8, 3)
    raw = zlib.decompress(chunks[b"IDAT"])
    assert len(raw) == h * (w + 1)
    rows = [raw[y * (w + 1) + 1:(y + 1) * (w + 1)] for y in range(h)]
    pal = [(r, g, b2) for r, g, b2 in struct.iter_unpack("BBB", chunks[b"PLTE"])]
    return w, h, rows, pal


def test_dump_maps_have_the_size_and_the_tiles_of_the_islands(dump: Path) -> None:
    earth = (RELEASED / "EARTH.RSC").read_bytes()
    tera = (RELEASED / "TERA.RSC").read_bytes()
    with (dump / "islands.csv").open(newline="") as f:
        rows = list(csv.DictReader(f))
    assert [int(r["objects"]) for r in rows] == [18, 45, 59, 74, 70, 85, 98, 85, 96, 31]
    for r in rows:
        w, h, pix, _ = read_png(dump / "maps" / f"island{int(r['island']):02d}.png")
        assert (w, h) == (int(r["width"]) * 16, int(r["height"]) * 16)
    # Island 1, the last column's bottom cell: no object stands there. Column by column, planes of 4 x 16.
    _, _, pix, _ = read_png(dump / "maps" / "island01.png")
    cell = earth[4 + 49 * 50 + 49]
    tile = tera[1 + 256 * cell:1 + 256 * cell + 256]
    for y in range(16):
        assert pix[49 * 16 + y][49 * 16:] == bytes(tile[(x % 4) * 64 + y * 4 + x // 4] for x in range(16))


def test_dump_palette(dump: Path) -> None:
    pal = read_png(dump / "maps" / "island01.png")[3]
    assert pal[0x10] == (0, 0, 0) and pal[0xF1] == (0, 0, 255)
    assert pal[0xD7] == pal[0x10 + 199]
    assert pal[0xE6] == tuple(48 * 255 // 63 for _ in range(3))      # single colour set after the cube
    assert pal[0xE9] == tuple(v * 255 // 63 for v in (63, 43, 33))   # side 0, people 0
    assert pal[0xFC] == tuple(v * 255 // 63 for v in (63, 43, 33))   # side 1 of island 1 has race 0 too
    pal2 = read_png(dump / "maps" / "island02.png")[3]
    assert pal2[0xFC] == tuple(v * 255 // 63 for v in (43, 23, 13))  # race 1


def test_dump_lists(dump: Path) -> None:
    with (dump / "images.csv").open(newline="") as f:
        images = list(csv.DictReader(f))
    assert len([i for i in images if i["file"] == "IMAGES.RSC"]) == 296
    second = [i for i in images if i["file"] == "IMAGE2.RSC"]
    assert len(second) == 53
    assert (second[52]["w"], second[52]["h"]) == ("320", "48")
    with (dump / "objects.csv").open(newline="") as f:
        assert len(list(csv.DictReader(f))) == 661
    with (dump / "music.csv").open(newline="") as f:
        events = list(csv.DictReader(f))
    assert len(events) == 2406 + 732 + 16 + 123 + 209 + 1500
    assert [e["command"] for e in events].count("end") == 6
    with (dump / "tiles.csv").open(newline="") as f:
        assert len(list(csv.DictReader(f))) == 219
    assert json.loads((dump / "setup.json").read_text())["language"] == "English"
    for name in ("images", "image2_start", "image2_newgame", "image2_title", "image2_play", "tiles", "font"):
        read_png(dump / f"{name}.png")


def test_dump_scores_and_saves(dump: Path) -> None:
    if not (REPACK / "SCORE.DAT").exists() or not (REPACK / "SLOT1.SAV").exists():
        pytest.skip("the repack is not here")
    scores = json.loads((dump / "scores.json").read_text())
    assert [s["points"] for s in scores][:4] == [14161, 0, 13039, 10917]
    assert [s["damaged"] for s in scores] == [False] * 4 + [True] * 5 + [False]
    save = json.loads((dump / "saves" / "SLOT1.json").read_text())
    assert save["island"] == 5 and len(save["objects"]) == 83 and save["turn"] == 1497


# ---------------------------------------------------------------- the ImHex patterns


def placements(name: str) -> dict[str, tuple[int, int]]:
    """TYPE NAME[COUNT] @ 0xPOS lines of a pattern: name -> (position, count)."""
    text = (IMHEX / name).read_text()
    found = re.findall(r"^\s*\w+ (\w+)(?:\[(\d+)\])? @ (0x[0-9A-Fa-f]+)", text, re.M)
    return {n: (int(pos, 16), int(count or 1)) for n, count, pos in found}


def test_imhex_images_match_the_tool() -> None:
    """The pattern has the groups one after another, so walking the file gives each group's position."""
    text = (IMHEX / "images_rsc.hexpat").read_text()
    branches = re.search(r"size\(\) == 85808\) \{(.*?)\} else \{(.*?)\n    \}", text, re.S)
    assert branches
    got = []
    for name, branch in zip(("IMAGES.RSC", "IMAGE2.RSC"), branches.groups()):
        data = (RELEASED / name).read_bytes()
        pos = 0
        for count in map(int, re.findall(r"^\s*Image \w+\[(\d+)\]", branch, re.M)):
            got.append((name, pos, count))
            for _ in range(count):
                width, height = struct.unpack_from("<HH", data, pos + 2)
                pos += 6 + width * height
        assert pos == len(data)
    r = run("--check")
    loads = re.findall(r"^LOAD (\S+) pos=0x([0-9a-f]+) images=(\d+)", r.stdout, re.M)
    assert len(loads) == 5
    assert sorted(got) == sorted((f, int(p, 16), int(n)) for f, p, n in loads)


def test_imhex_islands_match_the_exe() -> None:
    exe = (RELEASED / "ISLE.EXE").read_bytes()
    want = [(o, 1) for o in struct.unpack_from("<10i", exe, DGROUP + 0x99E)]
    assert sorted(placements("earth_rsc.hexpat").values()) == want


def test_every_format_has_a_pattern_and_a_note() -> None:
    for stem in ("images_rsc", "earth_rsc", "tera_rsc", "gsmall_fnt", "music_mbk", "slot_sav", "score_dat", "setup_dat"):
        text = (IMHEX / f"{stem}.hexpat").read_text()
        assert text.count("{") == text.count("}") and "#pragma endian little" in text
        note = re.search(r"docs/formats/(\w+\.md)", text)
        assert note and (REPO / "docs" / "formats" / note.group(1)).exists(), stem
