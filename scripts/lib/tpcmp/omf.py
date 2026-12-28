"""Read what tpcmp needs from an Intel OMF .OBJ (TASM output linked by TPC's {$L}): the length of its code segment
and the offsets of its PUBLIC symbols in that segment.

Why: TPC's /GD map lists no symbol of a {$L} module, so without this a build side cannot place the module's routines
(calls into them stay unresolved, and the unit's last Pascal routine seems to run to the end of the segment).
TPC links the module's code at the END of the unit's code segment, after the initialization stub (proved by
src/harness/lprobe, docs/UNITS.md), so module offset 0 = segment length - code length.

Records used: LNAMES (96h), SEGDEF (98h), PUBDEF (90h). The code segment is the one whose class or name is CODE.
"""
from dataclasses import dataclass, field
from pathlib import Path


class OmfError(ValueError):
    pass


@dataclass
class ObjModule:
    code_len: int
    publics: dict = field(default_factory=dict)  # NAME (upper) -> offset in the code segment


def _index(b, i):
    if b[i] & 0x80:
        return ((b[i] & 0x7F) << 8) | b[i + 1], i + 2
    return b[i], i + 1


def read(path) -> ObjModule:
    b = Path(path).read_bytes()
    names, segs, pubs = [""], [None], []
    i = 0
    while i + 3 <= len(b):
        typ, ln = b[i], int.from_bytes(b[i + 1:i + 3], "little")
        body = b[i + 3:i + 3 + ln - 1]  # without the checksum byte
        if typ == 0x96:  # LNAMES
            j = 0
            while j < len(body):
                n = body[j]
                names.append(body[j + 1:j + 1 + n].decode("ascii", "replace").upper())
                j += 1 + n
        elif typ == 0x98:  # SEGDEF (16-bit)
            acbp = body[0]
            j = 1
            if acbp >> 5 == 0:  # absolute: frame number and offset
                j += 3
            length = int.from_bytes(body[j:j + 2], "little")
            if acbp & 0x02:  # Big: 64 KB
                length = 0x10000
            j += 2
            seg_name, j = _index(body, j)
            cls_name, j = _index(body, j)
            segs.append((names[seg_name], names[cls_name], length))
        elif typ == 0x90:  # PUBDEF (16-bit)
            _grp, j = _index(body, 0)
            seg, j = _index(body, j)
            if seg == 0:
                j += 2  # base frame
            while j < len(body):
                n = body[j]
                name = body[j + 1:j + 1 + n].decode("ascii", "replace").upper()
                off = int.from_bytes(body[j + 1 + n:j + 3 + n], "little")
                _typ, j = _index(body, j + 3 + n)
                pubs.append((seg, name, off))
        elif typ == 0x8A:  # MODEND
            break
        i += 3 + ln
    code = [k for k, s in enumerate(segs) if s and "CODE" in (s[0], s[1])]
    if len(code) != 1:
        raise OmfError(f"{path}: expected one CODE segment, found {len(code)}")
    k = code[0]
    return ObjModule(segs[k][2], {n: o for s, n, o in pubs if s == k})
