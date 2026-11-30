"""Extract FAO-56 Tables 11, 12 and 22 verbatim from FAO's own HTML edition.

Source: Allen, Pereira, Raes & Smith (1998), Crop evapotranspiration, FAO
Irrigation and Drainage Paper 56, https://www.fao.org/4/x0490e/x0490e00.htm
  Table 11 (lengths of growth stages)  chapter 6, x0490e0b.htm
  Table 12 (single crop coefficients)  chapter 6, x0490e0b.htm
  Table 22 (root depth, p)              chapter 8, x0490e0e.htm

Usage: python3 -m pipeline.fao56_tables OUT_DIR [HTML_DIR]
Writes table11.csv, table12.csv, table22.csv with each row's group, crop
and sub-type exactly as printed, so every value used in the app can be
traced back to its printed row. Footnote markers are kept in a column.
"""
import csv
import html
import re
import subprocess
import sys
from pathlib import Path

BASE = "https://www.fao.org/4/x0490e/"
UA = "OmanAgriApp/1.0"


def _page(name, cache):
    p = Path(cache) / f"{name}.htm" if cache else None
    if p and p.exists():
        return p.read_text(encoding="latin-1")
    t = subprocess.run(["curl", "-s", "-L", "--max-time", "60", "-A", UA, BASE + name + ".htm"],
                       capture_output=True).stdout.decode("latin-1")
    if p:
        p.write_text(t, encoding="latin-1")
    return t


_SUPS: list = []


def _clean(c):
    # Footnote marks are printed as superscripts: keep them out of the value
    # (otherwise 1.15 with footnote 2 would read 1.152) and record them.
    # Ordinal endings (1st, 2nd) are superscripts too but belong to the word.
    c = re.sub(r"<sup[^>]*>\s*(st|nd|rd|th)\s*</sup>", r"\1", c, flags=re.I)
    for sup in re.findall(r"<sup[^>]*>(.*?)</sup>", c, flags=re.S | re.I):
        t = re.sub(r"<[^>]+>", "", sup).strip()
        if t:
            _SUPS.append(t)
    c = re.sub(r"<sup[^>]*>.*?</sup>", "", c, flags=re.S | re.I)
    c = re.sub(r"<[^>]+>", "", c)
    return re.sub(r"\s+", " ", html.unescape(c)).strip()


def _rows(page, marker, end_marker):
    """Rows of the table between [marker] and [end_marker] (the next table's
    title), so worked examples printed after the table are never read."""
    i = page.find(marker)
    if i < 0:
        raise SystemExit(f"{marker} not found")
    seg = page[i:]
    j = seg.find(end_marker)
    if j < 0:
        raise SystemExit(f"{end_marker} not found")
    seg = seg[:j]
    out = []
    for r in re.findall(r"<tr[^>]*>(.*?)</tr>", seg, flags=re.S | re.I):
        _SUPS.clear()
        cells = [_clean(c) for c in re.findall(r"<t[dh][^>]*>(.*?)</t[dh]>", r, flags=re.S | re.I)]
        if any(cells):
            # The row's footnote marks travel as a last, tagged cell.
            out.append(cells + ["§" + ",".join(_SUPS)])
    return out


def _notes(c):
    """Split the trailing footnote cell off a row."""
    if c and c[-1].startswith("§"):
        return c[:-1], c[-1][1:]
    return c, ""


def _split_footnote(name):
    """'Broccoli 3' -> ('Broccoli', '3'); trailing digits are footnote marks."""
    m = re.match(r"^(.*?)[\s]*((?:\d+,?\s*)+)$", name)
    if m and not re.search(r"\d", m.group(1)[-1:]):
        return m.group(1).strip(), m.group(2).replace(" ", "")
    return name, ""


def _num_range(v):
    v = v.replace("–", "-").replace(" ", "")
    m = re.match(r"^([\d.]+)(?:-([\d.]+))?$", v)
    if not m:
        return None, None
    lo = float(m.group(1))
    return lo, float(m.group(2)) if m.group(2) else lo


def table22(page):
    rows, group, crop = [], "", ""
    # Table 22 is followed directly by worked Example 35; stop where it begins.
    for c in _rows(page, "TABLE 22", "Estimate RAW for a full-grown")[1:]:
        c, sup = _notes(c)
        if len(c) == 1 or (len(c) < 3 and re.match(r"^[a-n]\. ", c[0])):
            if re.match(r"^[a-n]\. ", c[0]):
                group = c[0]
            continue
        if c[0] and len(c) >= 3 and not c[1] and not c[2]:
            crop = c[0]  # a crop with sub-types on the following rows
            continue
        if not c[0] and len(c) >= 4:
            name, sub, depth, p = crop, c[1].lstrip("- ").strip(), c[2], c[3]
        else:
            name, sub, depth, p = c[0], "", c[1], c[2]
            crop = name
        lo, hi = _num_range(depth)
        rows.append(dict(group=group, crop=name, subtype=sub, root_depth_min_m=lo, root_depth_max_m=hi,
                         p=p, footnotes=sup, printed_root_depth=depth))
    return rows


def _int(v):
    return int(v) if re.fullmatch(r"\d+", v or "") else None


def table11(page):
    """Stage lengths. A row starting with a number continues the crop above
    (another planting date or region). Lengths printed as '50/30' are kept
    as printed and left unparsed."""
    rows, group, crop = [], "", ""
    for c in _rows(page, "TABLE 11", "TABLE 12")[1:]:
        c, sup = _notes(c)
        if len(c) == 1:
            if re.match(r"^[a-p]\. ", c[0]):
                group = c[0]
            continue
        if len(c) >= 8 and not re.match(r"^\d", c[0]):
            crop, vals = c[0], c[1:8]
        elif len(c) >= 7 and re.match(r"^\d", c[0]):
            vals = c[0:7]
        else:
            continue
        ini, dev, mid, late, total = (_int(v) for v in vals[:5])
        rows.append(dict(group=group, crop=crop, footnotes=sup, l_ini=ini, l_dev=dev, l_mid=mid, l_late=late,
                         total=total, plant_date=vals[5], region=vals[6], printed="|".join(vals[:5])))
    return rows


def _f(v):
    v = (v or "").replace(",", ".").strip()
    return float(v) if re.fullmatch(r"\d+(\.\d+)?", v) else None


def table12(page):
    """Single crop coefficients. A group heading row may carry the Kc ini
    shared by the crops under it; a crop's own Kc ini, when printed, wins."""
    rows, group, group_ini, crop = [], "", None, ""
    for c in _rows(page, "TABLE 12", "TABLE 13")[1:]:
        c, sup = _notes(c)
        if c and re.match(r"^[a-p]\. ", c[0]):
            group, group_ini = c[0], _f(c[1]) if len(c) > 1 else None
            continue
        if len(c) >= 6 and not c[0]:
            sub, ini, mid, end, h = c[1].lstrip("- ").strip(), c[2], c[3], c[4], c[5]
        elif len(c) >= 5 and c[0]:
            if not any(c[1:5]):
                crop = c[0]
                continue
            crop, sub, ini, mid, end, h = c[0], "", c[1], c[2], c[3], c[4]
        else:
            continue
        own_ini = _f(ini)
        rows.append(dict(group=group, crop=crop, subtype=sub, footnotes=sup,
                         kc_ini=own_ini if own_ini is not None else group_ini,
                         kc_ini_from="row" if own_ini is not None else ("group" if group_ini is not None else ""),
                         kc_mid=_f(mid), kc_end=_f(end), printed_kc_mid=mid, printed_kc_end=end, max_height_m=h))
    return rows


def _write(path, rows):
    with open(path, "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=list(rows[0]))
        w.writeheader()
        w.writerows(rows)


def main(out, cache=None):
    out = Path(out)
    out.mkdir(parents=True, exist_ok=True)
    ch6 = _page("x0490e0b", cache)
    for name, rows in [("table11", table11(ch6)), ("table12", table12(ch6)), ("table22", table22(_page("x0490e0e", cache)))]:
        _write(out / f"{name}.csv", rows)
        print(name, len(rows))


if __name__ == "__main__":
    main(*sys.argv[1:])
