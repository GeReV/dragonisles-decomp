"""tpcmp tests: real TPC 6.0 builds of the fixtures under fixtures/{a,b,c,d}.

Copied from superkof-decomp 970c124, without the tests of Super Kof's own game. The tests that use the KBD unit as
their subject use this game's."""
import sys
import os
import re
import subprocess
from pathlib import Path

import pytest

HERE = Path(__file__).resolve().parent
REPO = HERE.parents[2]
FIX = HERE / "fixtures"
TPCMP = REPO / "scripts/tpcmp"
PASBUILD = REPO / "scripts/pasbuild"


@pytest.fixture(scope="session")
def builds(tmp_path_factory):
    root = Path(os.environ.get("TPCMP_FIXTURE_OUT") or tmp_path_factory.mktemp("fix"))
    out = {}
    for name, d in (("a", "a"), ("a2", "a"), ("b", "b"), ("c", "c"), ("d", "d")):
        o = root / name
        r = subprocess.run([str(PASBUILD), str(FIX / d / "FIX.PAS"), "--out", str(o)],
                           capture_output=True, text=True, timeout=300)
        assert r.returncode == 0, r.stderr
        out[name] = o / "FIX.EXE"
    return out


def tpcmp(new, orig_exe, orig_dir, new_dir, *extra):
    r = subprocess.run([str(TPCMP), str(new), "--orig-exe", str(orig_exe), "--orig-src", str(orig_dir),
                        "--src", str(new_dir), *extra], capture_output=True, text=True, timeout=300)
    return r.returncode, r.stdout + r.stderr


def rows(out):
    return {ln.split()[0]: ln.split()[-1] for ln in out.splitlines() if re.match(r"[0-9a-f]{4}:[0-9a-f]{4} ", ln)}


def test_identical(builds):
    rc, out = tpcmp(builds["a2"], builds["a"], FIX / "a", FIX / "a", "--gate")
    assert rc == 0, out
    assert rows(out) == {"0001:0000": "EXACT", "0001:0010": "EXACT", "0001:0020": "EXACT", "0001:0030": "EXACT"}
    assert "GATE: files identical" in out


def test_one_insn_changed(builds):
    rc, out = tpcmp(builds["b"], builds["a"], FIX / "a", FIX / "b", "--diff", "Total")
    assert rc == 1, out
    r = rows(out)
    assert r["0001:0000"] == r["0001:0010"] == r["0001:0030"] == "EXACT"
    assert r["0001:0020"].endswith("%")
    # the changed operand shows as a DS mismatch line (Table[1] vs Table[2])
    assert any(ln.startswith("~") or ln.startswith("-") for ln in out.split("== 0001:0020")[1].splitlines())


def test_reloc_masked(builds):
    rc, out = tpcmp(builds["c"], builds["a"], FIX / "a", FIX / "c")
    assert rc == 0, out
    r = rows(out)
    assert set(r.values()) <= {"EXACT", "EQUAL"}
    assert "EQUAL" in r.values()  # System's paragraph (and DGROUP) moved: equal only after normalising
    rc, out = tpcmp(builds["c"], builds["a"], FIX / "a", FIX / "c", "--gate")
    assert rc == 1 and "GATE: files differ" in out


def test_missing_code(builds):
    rc, out = tpcmp(builds["d"], builds["a"], FIX / "a", FIX / "d")
    assert rc == 3
    assert "Orphan" in out and "owns no code lines" in out


def test_missing_code_allowed_is_listed(builds):
    """--allow-dropped (work in progress): the routine is listed as DROPPED, never silently skipped."""
    rc, out = tpcmp(builds["d"], builds["a"], FIX / "a", FIX / "d", "--allow-dropped")
    assert "DROPPED" in out and "Orphan" in out, out


# ---- final-review fixes (2026-12-10) -------------------------------------------------------


def _kbd_cmp(d, exe, *extra):
    r = subprocess.run([str(TPCMP), str(exe), "--src", str(d), "--only", "KBD", *extra],
                       capture_output=True, text=True, timeout=300)
    return r.returncode, r.stdout + r.stderr


def test_nothing_compared_is_an_error(builds):
    """I1: zero routines and zero segments, or an --only naming no rebuild segment, is exit 3."""
    r = subprocess.run([str(TPCMP), str(builds["a"]), "--orig-exe", str(builds["a"]), "--orig-src",
                        str(FIX / "a"), "--src", str(FIX / "a"), "--only", "NOSUCH"],
                       capture_output=True, text=True, timeout=300)
    assert r.returncode == 3, r.stdout + r.stderr


def test_rtl_rawcheck(tmp_path):
    """The raw runtime check: RTL0's runtime differs from ISLE.EXE's only by relocations and data shifts, one per
    unit block; one flipped byte is caught."""
    o = tmp_path / "RTL0"
    r = subprocess.run([str(PASBUILD), str(REPO / "src/harness/RTL0.PAS"), "--out", str(o)],
                       capture_output=True, text=True, timeout=300)
    assert r.returncode == 0, r.stderr
    check = REPO / "scripts/rtl-rawcheck"
    r = subprocess.run([str(check), str(o / "RTL0.EXE")], capture_output=True, text=True, timeout=120)
    assert r.returncode == 0, r.stdout + r.stderr
    assert "DOS     identical" in r.stdout, r.stdout
    assert "CRT     reloc 3, var 73" in r.stdout and "SYSTEM  reloc 3, const 87, var 9" in r.stdout, r.stdout
    assert "shift const: +2a04 for original 2a08..2a46" in r.stdout, r.stdout
    assert "shift var: +cbaa for original cef2..d152" in r.stdout, r.stdout
    crt = int(re.search(r"^\s*([0-9A-F]{5})H\s+[0-9A-F]{5}H\s+[0-9A-F]{5}H\s+CRT\s", (o / "RTL0.MAP").read_text(
        encoding="latin-1"), re.M).group(1), 16)
    exe = bytearray((o / "RTL0.EXE").read_bytes())
    hdr = int.from_bytes(exe[8:10], "little") * 16
    exe[hdr + crt + 0x100] ^= 1                        # a byte inside CRT
    (o / "RTL0.EXE").write_bytes(exe)
    r = subprocess.run([str(check), str(o / "RTL0.EXE")], capture_output=True, text=True, timeout=120)
    assert r.returncode == 1 and "UNEXPLAINED CRT+0100" in r.stdout, r.stdout


def test_rtl_rawcheck_lone_shift_is_unexplained(tmp_path):
    """A data address changed by one byte gives a shift no other word shares: a piece with one address is a
    difference, not a new unit block (rtl-rawcheck's piecewise shifts, 2026-12-18)."""
    o = tmp_path / "RTL0"
    r = subprocess.run([str(PASBUILD), str(REPO / "src/harness/RTL0.PAS"), "--out", str(o)],
                       capture_output=True, text=True, timeout=300)
    assert r.returncode == 0, r.stderr
    crt = int(re.search(r"^\s*([0-9A-F]{5})H\s+[0-9A-F]{5}H\s+[0-9A-F]{5}H\s+CRT\s", (o / "RTL0.MAP").read_text(
        encoding="latin-1"), re.M).group(1), 16)
    exe = bytearray((o / "RTL0.EXE").read_bytes())
    hdr = int.from_bytes(exe[8:10], "little") * 16
    exe[hdr + crt + 0x50] ^= 0x10                      # the low byte of a Crt variable's address (CRT+0050)
    (o / "RTL0.EXE").write_bytes(exe)
    r = subprocess.run([str(REPO / "scripts/rtl-rawcheck"), str(o / "RTL0.EXE")], capture_output=True, text=True,
                       timeout=120)
    assert r.returncode == 1 and "UNEXPLAINED CRT+0050: a lone var shift" in r.stdout, r.stdout


def test_rtl_rawcheck_short_segment(tmp_path):
    """A build segment shorter than the original's is a length difference, not a pass on its first bytes: the
    original's length is the distance to its next segment, less under 16 bytes of padding (final review, 2026-12-18)."""
    o = tmp_path / "RTL0"
    r = subprocess.run([str(PASBUILD), str(REPO / "src/harness/RTL0.PAS"), "--out", str(o)],
                       capture_output=True, text=True, timeout=300)
    assert r.returncode == 0, r.stderr
    mp = o / "RTL0.MAP"
    text = mp.read_text(encoding="latin-1")
    m = re.search(r"^(\s*)([0-9A-F]{5})H\s+[0-9A-F]{5}H\s+[0-9A-F]{5}H(\s+SYSTEM\s)", text, re.M)
    start = int(m.group(2), 16)
    line = f"{m.group(1)}{m.group(2)}H {start + 0xC0:05X}H {0xC1:05X}H{m.group(3)}"
    mp.write_text(text[:m.start()] + line + text[m.end():], encoding="latin-1")
    r = subprocess.run([str(REPO / "scripts/rtl-rawcheck"), str(o / "RTL0.EXE"), "--segment", "SYSTEM"],
                       capture_output=True, text=True, timeout=120)
    assert r.returncode == 1 and "SYSTEM: length 193 differs from the original's" in r.stdout, r.stdout


def test_rtl0_runtime_segments_equal(tmp_path):
    """RTL0 links the game's runtime set: tpcmp finds DOS exact and CRT, SYSTEM equal against ISLE.EXE, with the
    runtime's DGROUP objects owned by their unit (symbols/ISLE/data.csv: Crt_*, System_* labels)."""
    o = tmp_path / "RTL0"
    r = subprocess.run([str(PASBUILD), str(REPO / "src/harness/RTL0.PAS"), "--out", str(o)],
                       capture_output=True, text=True, timeout=300)
    assert r.returncode == 0, r.stderr
    r = subprocess.run([str(TPCMP), str(o / "RTL0.EXE"), "--no-routines", "--segment", "DOS", "--segment", "CRT",
                        "--segment", "SYSTEM"], capture_output=True, text=True, timeout=300)
    assert r.returncode == 0, r.stdout + r.stderr
    got = {ln.split()[0]: ln.split()[-1] for ln in r.stdout.splitlines()
                          if ln.split() and ln.split()[0] in ("DOS", "CRT", "SYSTEM")}
    assert got == {"DOS": "EXACT", "CRT": "EQUAL", "SYSTEM": "EQUAL"}, r.stdout
    # System's last instruction is `retf 0008` (CA 08 00): its final 00 byte is code, not padding
    size = {ln.split()[0]: ln.split()[-3:-1] for ln in r.stdout.splitlines() if ln.startswith("SYSTEM ")}
    assert size["SYSTEM"] == ["5505", "5505"], r.stdout
    assert "dgroup CRT/var: shift 0xcbaa" in r.stdout and "dgroup SYSTEM/var: shift 0xcbaa" in r.stdout, r.stdout


# ---- the game's own units (from Super Kof's KBD-based tests) ------------------------------------


def test_milestones_regression(tmp_path):
    """Step 0 and every finished game unit stay at 100%: guards every normaliser change against the real game."""
    objs = tmp_path / "obj"
    r = subprocess.run([str(REPO / "scripts/asmbuild"), str(REPO / "src/TIMER.ASM"), "--out", str(objs)],
                       capture_output=True, text=True, timeout=300)
    assert r.returncode == 0, r.stderr
    dropped = "--allow-dropped"   # these harnesses reach one unit; the units it uses are only partly linked
    for prog, extra in (("RTL0", ["--no-routines", "--segment", "DOS", "--segment", "CRT", "--segment", "SYSTEM"]),
                        ("K_KBD", ["--only", "KBD", "--segment", "KBD"]),
                        ("K_LNG", ["--only", "LANG", "--segment", "LANG"]),
                        ("K_MOU", ["--only", "MOUSE", "--segment", "MOUSE", dropped]),
                        ("K_SND", ["--only", "SOUND", "--segment", "SOUND", dropped]),
                        ("K_VGA", ["--only", "VGA", "--segment", "VGA", dropped]),
                        ("K_ENG", ["--only", "ENGINE", "--segment", "ENGINE", dropped]),
                        ("K_SCR", ["--only", "SCREENS", "--segment", "SCREENS", dropped])):
        o, h = tmp_path / prog, REPO / "src/harness"
        r = subprocess.run([str(PASBUILD), str(h / f"{prog}.PAS"), "--units", str(h), "--units", str(objs), "--out", str(o)],
                           capture_output=True, text=True, timeout=300)
        assert r.returncode == 0, r.stderr
        r = subprocess.run([str(TPCMP), str(o / f"{prog}.EXE"), "--src", str(h), *extra],
                           capture_output=True, text=True, timeout=300)
        m = re.search(r"^-- (\d+)/(\d+) equal", r.stdout, re.M)
        assert m and m.group(1) == m.group(2) != "0", r.stdout + r.stderr
        # Lang's two pointer tables hold segment addresses, which only the whole program can reproduce
        bad = set(re.findall(r"^DATA MISMATCH: (\S+)", r.stdout, re.M))
        assert bad <= {"lng_Messages", "lng_Stories"}, r.stdout


def _edited(path, edit):
    """The file's text after edit(text); None = unedited. An edit that changes nothing would leave its test checking
    nothing, so it fails."""
    old = path.read_text(encoding="utf-8")
    if edit is None:
        return old
    new = edit(old)
    assert new != old, f"{path.name}: the edit matched nothing"
    return new


def _kbd_variant(tmp_path, edit):
    """Copy KBD.PAS + the harness into tmp, apply edit(text) to KBD.PAS, build K_KBD there."""
    d = tmp_path / "src"
    d.mkdir()
    for p in [*(REPO / "src/harness").glob("*.PAS"), *(REPO / "src/harness").glob("*.INC")]:
        (d / p.name).write_bytes(p.read_bytes())
    (d / "KBD.PAS").write_text(_edited(REPO / "src/KBD.PAS", edit))
    o = tmp_path / "out"
    r = subprocess.run([str(PASBUILD), str(d / "K_KBD.PAS"), "--out", str(o)],
                       capture_output=True, text=True, timeout=300)
    assert r.returncode == 0, r.stderr
    return d, o / "K_KBD.EXE"


def _kbd_cmp(d, exe, *extra):
    r = subprocess.run([str(TPCMP), str(exe), "--src", str(d), "--only", "KBD", *extra],
                       capture_output=True, text=True, timeout=300)
    return r.returncode, r.stdout + r.stderr


def test_wrong_typed_constant_object(tmp_path):
    """C1: a reference to a different typed constant must not be EQUAL via a self-validating shift."""
    d, exe = _kbd_variant(tmp_path, lambda t: t.replace(
        "SC_NUM, SC_SCROLL];", "SC_NUM, SC_SCROLL];\n  Wrong: set of Byte = [1];").replace(
        "in NotQueued)", "in Wrong)"))
    rc, out = _kbd_cmp(d, exe)
    assert rc == 1, out
    assert rows(out)["24ad:0000"] != "EQUAL", out


def test_typed_constant_bytes(tmp_path):
    """C1b: a typed constant's initial bytes are compared (spec 5.3 Data)."""
    d, exe = _kbd_variant(tmp_path, lambda t: t.replace(
        "[SC_CTRL, SC_LSHIFT, SC_RSHIFT, SC_ALT, SC_CAPS, SC_NUM, SC_SCROLL]", "[1, 2, 3]"))
    rc, out = _kbd_cmp(d, exe)
    assert rc == 1, out
    assert "kbd_NotQueued" in out and "DATA MISMATCH" in out, out


def test_unlinked_section_not_compared(tmp_path):
    """Smart linking drops a whole declaration section nobody references: a typed constant in a section of its own
    that nothing uses is 'not linked', not a DATA MISMATCH. The unit has no such section, so the variant adds one,
    annotated with the address of a constant of Lang, which this harness does not use."""
    d, exe = _kbd_variant(tmp_path, lambda t: t.replace(
        "var\n  { GLOBAL: ISLE 2690:ce74 kbd_Down }",
        "const\n  { GLOBAL: ISLE 2690:09d8 kbd_Unused }\n  Unused: array[1..4] of Byte = (1, 2, 3, 4);\n\n"
        "var\n  { GLOBAL: ISLE 2690:ce74 kbd_Down }"))
    rc, out = _kbd_cmp(d, exe, "--segment", "SYSTEM")
    assert rc == 0, out
    assert "DATA MISMATCH" not in out, out
    line = next(x for x in out.splitlines() if x.startswith("data not linked"))
    assert "kbd_Unused" in line, out


def test_source_changed_after_build(tmp_path):
    """I2: annotations read from a source other than the one compiled -> exit 3, never a mispairing."""
    d, exe = _kbd_variant(tmp_path, None)
    (d / "KBD.PAS").write_text("\n" * 25 + (d / "KBD.PAS").read_text())
    rc, out = _kbd_cmp(d, exe)
    assert rc == 3, out
    assert "KBD.PAS" in out, out


def test_src_dir_wins_over_repo(tmp_path):
    """I2: a --src copy of a unit is the one annotations are read from (as pasbuild compiles it)."""
    d, exe = _kbd_variant(tmp_path, lambda t: "{ shifted }\n" * 25 + t)
    rc, out = _kbd_cmp(d, exe)
    assert rc == 0, out


# ---- SOUND: a {$L} module's routines and `add r16,offset` addresses ------------------------------------

ASMBUILD = REPO / "scripts/asmbuild"


def _snd_variant(tmp_path, edit):
    """Copy SOUND.PAS + the harness into tmp, apply edit(text) to SOUND.PAS, assemble TIMER and build K_SND there."""
    d = tmp_path / "src"
    d.mkdir()
    for p in [*(REPO / "src/harness").glob("*.PAS")]:
        (d / p.name).write_bytes(p.read_bytes())
    (d / "SOUND.PAS").write_text(_edited(REPO / "src/SOUND.PAS", edit))
    objs = tmp_path / "obj"
    r = subprocess.run([str(ASMBUILD), str(REPO / "src/TIMER.ASM"), "--out", str(objs)],
                       capture_output=True, text=True, timeout=300)
    assert r.returncode == 0, r.stderr
    o = tmp_path / "out"
    r = subprocess.run([str(PASBUILD), str(d / "K_SND.PAS"), "--units", str(objs), "--out", str(o)],
                       capture_output=True, text=True, timeout=300)
    assert r.returncode == 0, r.stderr
    r = subprocess.run([str(TPCMP), str(o / "K_SND.EXE"), "--src", str(d), "--only", "SOUND", "--segment", "SOUND",
                        "--allow-dropped"], capture_output=True, text=True, timeout=300)
    return r.returncode, r.stdout + r.stderr


def test_obj_module_routines_placed(tmp_path):
    """The annotations on `external` declarations place TIMER.OBJ's routines from the OBJ's publics (the map lists
    none), so calls into them resolve and the init stub ends where the module's first routine begins."""
    rc, out = _snd_variant(tmp_path, None)
    assert rc == 0, out
    rw = rows(out)
    for k in ("22ef:128a", "22ef:1299", "22ef:12be", "22ef:1302", "22ef:1315", "22ef:0dbe", "22ef:0d57", "22ef:00dc"):
        assert rw.get(k) in ("EQUAL", "EXACT"), (k, out)


def test_add_offset_to_another_object_fails(tmp_path):
    """`with Voices[..]` compiles to `add di,offset Voices`: aiming it at a different array of the same type must not
    pass as EQUAL (the add immediate is a checked address, not a literal)."""
    def edit(t):
        t = t.replace("  Unused1: Byte;", "  VoicesX: array[0..8] of TVoice;\n  Unused1: Byte;", 1)
        i = t.index("{ FUNCTION: ISLE 22ef:0216 ")
        return t[:i] + t[i:].replace("  with Voices[Voice] do", "  with VoicesX[Voice] do", 1)
    rc, out = _snd_variant(tmp_path, edit)
    assert rc == 1, out
    assert rows(out)["22ef:0216"] not in ("EQUAL", "EXACT"), out


def test_last_routine_trim_stops_at_instruction_boundary():
    """Dropping a segment's trailing 00 padding must not cut `retf 0008` (CA 08 00) to `CA 08` (1c62:14d4)."""
    sys.path.insert(0, str(REPO / "scripts/lib"))
    from tpcmp.sides import _insn_boundary

    code = bytes.fromhex("89ec5dca0800") + bytes(10)
    assert _insn_boundary(code, 0x1535, 0x1535 + 5) == 0x1535 + 6
    assert _insn_boundary(code, 0x1535, 0x1535 + 6) == 0x1535 + 6


def test_isle_byte_identical(tmp_path):
    """The whole game: src/ISLE.PAS (with TIMER.OBJ from src/TIMER.ASM) builds to a file identical to
    orig/released/ISLE.EXE but for its known difference, and tpcmp --gate finds every routine exact and every typed constant equal."""
    objs = tmp_path / "obj"
    r = subprocess.run([str(REPO / "scripts/asmbuild"), str(REPO / "src/TIMER.ASM"), "--out", str(objs)],
                       capture_output=True, text=True, timeout=300)
    assert r.returncode == 0, r.stderr
    o = tmp_path / "ISLE"
    r = subprocess.run([str(PASBUILD), str(REPO / "src/ISLE.PAS"), "--units", str(objs), "--out", str(o)],
                       capture_output=True, text=True, timeout=600)
    assert r.returncode == 0, r.stderr
    sys.path.insert(0, str(REPO / "scripts/lib"))
    from tpcmp import delta
    assert delta.release((o / "ISLE.EXE").read_bytes()) == (REPO / "orig/released/ISLE.EXE").read_bytes()
    r = subprocess.run([str(TPCMP), str(o / "ISLE.EXE"), "--gate"], capture_output=True, text=True, timeout=300)
    assert r.returncode == 0, r.stdout + r.stderr
    m = re.search(r"^-- (\d+)/(\d+) equal, (\d+) exact", r.stdout, re.M)
    assert m and m.group(1) == m.group(2) == m.group(3), r.stdout
    assert " 0 mismatched, 2 unchecked (no learned shift): TitleWave, EndWave" in r.stdout and "GATE: files identical" in r.stdout, r.stdout


def hebrew_lines_without_text(src):
    """Source lines holding Hebrew text (two or more CP862 letter codes #$80..#$9A in a row) with no
    `{ logical '...' }` comment on the line or on the two lines above (above a GLOBAL annotation, or the first
    line of a statement that continues)."""
    bad = []
    for f in sorted(list(src.glob("*.PAS")) + list(src.glob("*.INC"))):
        lines = f.read_text(encoding="utf-8").split("\n")
        for i, t in enumerate(lines):
            if re.search(r"#\$(?:8[0-9A-F]|9[0-9A])(?:' ')?#\$(?:8[0-9A-F]|9[0-9A])", t):
                if not any("{ logical '" in u for u in lines[max(0, i - 2):i + 1]):
                    bad.append(f"{f.name}:{i + 1}")
    return bad


def test_hebrew_text_has_readable_comment():
    """README: Hebrew bytes are written as #$xx codes, with the readable text in a comment."""
    assert hebrew_lines_without_text(REPO / "src") == []
