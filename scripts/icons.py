#!/usr/bin/env python3
"""Adds the shell's icons to shell/Icons.js, from react-icons' own source in a checkout of the
Artemis console (Game-icons, CC BY 3.0; Font Awesome Free, CC BY 4.0).

    scripts/icons.py                      # console at ../ArtemisRev2, or ARTEMIS_CONSOLE=<path>

Icons.js maps a key to an outline for QtQuick.Shapes (shell/Icon.qml). Keys already in the file and
not listed here (the command card's letters, cog, speaker: captured from the console's own DOM)
are kept as they are. Path data is rewritten as absolute M/L/C/Q/A/Z commands: Game-icons writes
compact relative paths with implicit repeats, and plain absolute paths are the safer input.
"""
import json
import os
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CONSOLE = Path(os.environ.get("ARTEMIS_CONSOLE", ROOT.parent / "ArtemisRev2"))
TARGET = ROOT / "shell" / "Icons.js"

# key -> the react-icons export it is drawn from. Tool keys are the catalog's ids (shell/world/start.mjs).
PICKS = {
    # groups
    "group-offense": "GiCrossedSwords", "group-office": "FaBriefcase",
    # defense
    "signals": "GiRadarSweep", "detections": "GiSiren", "network": "GiMeshNetwork", "endpoints": "FaLaptop",
    "hunt": "GiBinoculars", "timeline": "GiBackwardTime", "packets": "GiCubes", "memory": "FaMemory", "disk": "FaHdd",
    "specimens": "GiBiohazard", "reverse": "GiMicroscope",
    "cases": "GiOpenFolder", "playbooks": "GiRuleBook", "containment": "FaLock", "evidence": "FaFingerprint",
    "weaknesses": "GiCrackedShield", "identities": "FaIdCard", "cloud": "FaCloud", "baselines": "FaFileAlt",
    # offense
    "hosts": "GiRadarDish", "names": "FaSitemap", "webchecks": "GiSpiderWeb", "content": "GiTreasureMap",
    "paths": "GiPathDistance", "protocols": "GiConversation", "sweep": "GiBroom", "passwords": "GiSkeletonKey",
    "validate": "GiLockPicking", "emulate": "GiDominoMask", "wireless": "GiRadioTower", "exercise": "GiFishingHook",
    "findings": "GiPositionMarker", "report": "GiScrollUnfurled",
    # office
    "mail": "GiEnvelope", "calendar": "GiCalendar", "messages": "GiChatBubble", "meetings": "GiVideoConference",
    "documents": "GiQuillInk", "sheets": "GiAbacus", "slides": "GiFilmProjector", "notes": "GiNotebook", "reader": "GiSpectacles",
    "browser": "GiCompass", "files": "GiFiles", "vault": "GiStrongbox",
    # system
    "terminal": "FaTerminal", "editor": "FaCode", "notebooks": "GiAtom", "containers": "GiCargoCrate", "machines": "GiServerRack",
    "source": "FaCodeBranch", "connections": "FaNetworkWired", "displays": "FaDesktop", "software": "FaBoxOpen",
    "accounts": "GiHouseKeys", "logs": "FaListUl", "monitor": "GiSpeedometer",
    # the panel's own controls
    "notices": "FaBell", "notices-quiet": "FaBellSlash",
    "capture": "FaCamera", "search": "FaSearch", "operator": "FaUser", "lock": "FaLock", "signout": "FaSignOutAlt", "restart": "FaRedo", "shutdown": "FaPowerOff",
}
# Drawn here: the Artemis mark and open silhouettes that stay clear at 16 px.
OWN = {
    "group-defense": {"w": 24, "h": 24, "fill": "M12 5 L18 6.8 V10 Q18 15.5 12 19 Z",
                      "stroke": "M12 1.8 L21 4.5 V10 Q21 18 12 22 Q3 18 3 10 V4.5 Z", "strokeWidth": 2},
    "group-system": {"w": 24, "h": 24, "fill": "M9 9 H15 V15 H9 Z",
                     "stroke": "M5 5 H19 V19 H5 Z M8 2 V5 M12 2 V5 M16 2 V5 M8 19 V22 M12 19 V22 M16 19 V22 "
                               "M2 8 H5 M2 12 H5 M2 16 H5 M19 8 H22 M19 12 H22 M19 16 H22", "strokeWidth": 1.8},
    "exposure": {"w": 24, "h": 24, "fill": "M0 0",
                 "stroke": "M2 12 A10 10 0 1 0 22 12 A10 10 0 1 0 2 12 Z M12 2 C6 6 6 18 12 22 C18 18 18 6 12 2 Z M3 8.5 H21 M3 15.5 H21", "strokeWidth": 1.7},
    "console": {"w": 32, "h": 32, "fill": "M12 16 A4 4 0 1 0 20 16 A4 4 0 1 0 12 16 Z",
                "stroke": "M16 2 L28 9 L28 23 L16 30 L4 23 L4 9 Z M16 2 L16 12 M19.5 14 L28 9 M12.5 14 L4 9 M16 20 L16 30", "strokeWidth": 2},
}
# Tools drawn with an icon the file already holds.
SAME = {"settings": "cog", "sound": "speaker", "artemis": "P", "intel": "group-system"}

CMD = re.compile(r"[\s,]*([MmLlHhVvCcSsQqTtAaZz])")
NUM = re.compile(r"[\s,]*([-+]?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?)")
FLAG = re.compile(r"[\s,]*([01])")
ARGS = {"M": 2, "L": 2, "H": 1, "V": 1, "C": 6, "S": 4, "Q": 4, "T": 2, "A": 7, "Z": 0}


def segments(d):
    """(command, arguments) for every segment, implicit repeats made explicit. An arc's two flags
    are read as single digits: minified paths glue them to the number that follows."""
    i, cmd = 0, None
    while True:
        m = CMD.match(d, i)
        if m:
            cmd, i = m.group(1), m.end()
        elif not d[i:].strip(" ,\n\t"):
            return
        elif cmd is None or cmd in "Zz":
            raise ValueError("path data: %r" % d[i:i + 20])
        elif cmd in "Mm":
            cmd = "L" if cmd == "M" else "l"  # extra pairs after a moveto are linetos
        args = []
        for k in range(ARGS[cmd.upper()]):
            m = (FLAG if cmd in "Aa" and k in (3, 4) else NUM).match(d, i)
            if not m:
                raise ValueError("path data: %r" % d[i:i + 20])
            args.append(float(m.group(1)))
            i = m.end()
        yield cmd, args


def normalise(d):
    """Absolute M/L/C/Q/A/Z only: relative commands, H/V and S/T resolved here."""
    out = []
    x = y = sx = sy = 0.0
    last_c = last_q = None  # reflected control points for S / T
    for cmd, a in segments(d):
        up, rel = cmd.upper(), cmd.islower()
        ox, oy = (x, y) if rel else (0.0, 0.0)
        if up == "Z":
            out.append("Z")
            x, y = sx, sy
            last_c = last_q = None
        elif up == "M":
            x, y = a[0] + ox, a[1] + oy
            sx, sy = x, y
            out.append(f"M{x:g} {y:g}")
            last_c = last_q = None
        elif up in ("L", "H", "V"):
            if up == "H":
                x = a[0] + (x if rel else 0)
            elif up == "V":
                y = a[0] + (y if rel else 0)
            else:
                x, y = a[0] + ox, a[1] + oy
            out.append(f"L{x:g} {y:g}")
            last_c = last_q = None
        elif up in ("C", "S"):
            if up == "C":
                c1 = (a[0] + ox, a[1] + oy)
                c2, e = (a[2] + ox, a[3] + oy), (a[4] + ox, a[5] + oy)
            else:
                c1 = (2 * x - last_c[0], 2 * y - last_c[1]) if last_c else (x, y)
                c2, e = (a[0] + ox, a[1] + oy), (a[2] + ox, a[3] + oy)
            out.append(f"C{c1[0]:g} {c1[1]:g} {c2[0]:g} {c2[1]:g} {e[0]:g} {e[1]:g}")
            last_c, last_q = c2, None
            x, y = e
        elif up in ("Q", "T"):
            if up == "Q":
                c, e = (a[0] + ox, a[1] + oy), (a[2] + ox, a[3] + oy)
            else:
                c = (2 * x - last_q[0], 2 * y - last_q[1]) if last_q else (x, y)
                e = (a[0] + ox, a[1] + oy)
            out.append(f"Q{c[0]:g} {c[1]:g} {e[0]:g} {e[1]:g}")
            last_q, last_c = c, None
            x, y = e
        elif up == "A":
            x, y = a[5] + ox, a[6] + oy
            out.append(f"A{a[0]:g} {a[1]:g} {a[2]:g} {int(a[3])} {int(a[4])} {x:g} {y:g}")
            last_c = last_q = None
    return " ".join(out)


SOURCES = {}


def definition(name):
    """The icon's tree as react-icons holds it: GenIcon({...}) in <set>/index.mjs."""
    prefix = name[:2].lower()
    if prefix not in SOURCES:
        SOURCES[prefix] = (CONSOLE / "node_modules" / "react-icons" / prefix / "index.mjs").read_text()
    text = SOURCES[prefix]
    at = text.find("export function %s (props)" % name)
    if at < 0:
        raise KeyError(name)
    a = text.index("GenIcon(", at) + len("GenIcon(")
    return json.loads(text[a:text.index(")(props)", a)])


def outline(name):
    tree = definition(name)
    box = [float(n) for n in tree["attr"]["viewBox"].split()]
    paths = []

    def walk(node):
        if node["tag"] == "path":
            paths.append(node["attr"]["d"])
        elif node["tag"] not in ("svg", "g"):
            raise ValueError("%s holds a <%s>" % (name, node["tag"]))
        for child in node.get("child", []):
            walk(child)

    walk(tree)
    return {"w": box[2], "h": box[3], "fill": normalise(" ".join(paths))}


if __name__ == "__main__":
    text = TARGET.read_text()
    icons = json.loads(text[text.index("var icons = ") + len("var icons = "):text.rindex(";")])
    for key, name in PICKS.items():
        icons[key] = outline(name)
    icons.update(OWN)
    for key, other in SAME.items():
        icons[key] = icons[other]
    TARGET.write_text(
        ".pragma library\n// Icon outlines for QtQuick.Shapes (Icon.qml). The command card's, the cog and the speaker were\n"
        "// captured from the console's rendered DOM; the rest come from react-icons' source: Game-icons\n"
        "// (CC BY 3.0) and Font Awesome Free (CC BY 4.0). Generated by scripts/icons.py: do not edit.\nvar icons = "
        + json.dumps(icons, indent=1) + ";\n")
    print(len(icons), "icons,", TARGET.stat().st_size // 1024, "KB")
