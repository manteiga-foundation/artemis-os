"""Checks against the running VM desktop, over SSH (host alias nixos-vm).

    python3 -m unittest discover -s tests -v
"""
import json
import os
import re
import shlex
import subprocess
import time
import unittest
from pathlib import Path

# The session's compositor is the first instance running (a directory may outlive its instance).
HYPR = ('export XDG_RUNTIME_DIR=/run/user/$(id -u); '
        'export HYPRLAND_INSTANCE_SIGNATURE=$(hyprctl instances | head -1 | tr -d : | cut -c10-); ')


def vm(cmd):
    r = subprocess.run(["ssh", "-o", "BatchMode=yes", "nixos-vm", cmd], capture_output=True, text=True, timeout=60)
    return r.stdout


def hyprctl(args):
    return vm(HYPR + "hyprctl " + args)


def config(name):
    """A configuration as the session finds it: the operator's own copy, else the system's."""
    return vm("cat ~/.config/%s 2>/dev/null || cat /etc/xdg/%s" % (name, name))


# --- The suite opens, moves and closes windows of its own. The operator's are put back where they were.
_BEFORE = {}


def desk():
    return {c["address"]: (c["workspace"]["name"], [t for t in c["tags"] if t.startswith("minimized-from-")])
            for c in json.loads(hyprctl("clients -j") or "[]")}


def setUpModule():
    _BEFORE["windows"] = desk()
    _BEFORE["workspace"] = json.loads(hyprctl("activeworkspace -j"))["id"]


def tearDownModule():
    shell("local")
    now = desk()
    for address, (place, tags) in _BEFORE["windows"].items():
        if address not in now or now[address][0] == place:
            continue
        where = "address:" + address
        if place == "special:minimized" and tags:
            hyprctl("dispatch 'hl.dsp.window.move({ workspace = \"%s silent\", window = \"%s\" })' > /dev/null" % (tags[0].rsplit("-", 1)[1], where))
            hyprctl("eval 'require(\"windows\").minimize(\"%s\")' > /dev/null" % where)
        else:
            hyprctl("dispatch 'hl.dsp.window.move({ workspace = \"%s silent\", window = \"%s\" })' > /dev/null" % (place, where))
    hyprctl("dispatch 'hl.dsp.focus({ workspace = %d })' > /dev/null" % _BEFORE["workspace"])
    after = desk()
    moved = {a for a, was in _BEFORE["windows"].items() if a in after and after[a] != was}
    assert not moved, "windows left out of place: %s" % moved


# --- The shell (shell/, Quickshell). It is driven through its own IPC and judged by what is on
# --- screen: layers, a virtual pointer, pixels of a screenshot.
SESSION = HYPR + 'export WAYLAND_DISPLAY=$(ls $XDG_RUNTIME_DIR | grep -E "^wayland-[0-9]+$" | head -1); '
STRIP_H = 58  # the header's band, layout pixels
# Theme.js `levels`: the condition's colour at each level, lowest to highest.
TONES = [(0x7B, 0x98, 0xF0), (0xD6, 0xE0, 0xFC), (0xE0, 0xB8, 0x5C), (0xF2, 0x82, 0x3A), (0xFF, 0x5A, 0x6A)]
GOLD = TONES[2]
# A minute of the scenario at each level (shell/world/scenario.mjs).
LEVEL_MINUTES = [9 * 60 + 12, 10 * 60, 10 * 60 + 8, 10 * 60 + 21, 10 * 60 + 58]
CALM, DEVELOPING = LEVEL_MINUTES[0], LEVEL_MINUTES[3]


def shell(*args):
    # Quoted: a peer's key holds a ">", which the VM's shell would take for a redirection.
    return vm(SESSION + "quickshell ipc -c artemis call artemis " + " ".join(shlex.quote(str(a)) for a in args)).strip()


def layers():
    return hyprctl("layers")


def layout_width():
    m = json.loads(hyprctl("monitors -j"))[0]
    return round(m["width"] / m["scale"])


def pointer(x, y, click=False):
    # A warp alone does not reach Qt: follow it with one real event from a virtual pointer.
    vm(SESSION + "hyprctl dispatch 'hl.dsp.cursor.move({x=%d, y=%d})' > /dev/null; sleep 0.2; "
       "wlrctl pointer move 1 1; sleep 0.2; %s" % (x, y, "wlrctl pointer click left" if click else "true"))


def park():
    pointer(900, 700)


_GRID = None


def grid():
    """The screen's scale, and the fewest layout pixels that make a whole number of the screen's
    own (5 at a scale of 1.6)."""
    global _GRID
    if _GRID is None:
        scale = json.loads(hyprctl("monitors -j"))[0]["scale"]
        _GRID = scale, next(n for n in range(1, 101) if abs(n * scale - round(n * scale)) < 1e-6)
    return _GRID


class Shot:
    """A region of the screen as pixels (a PPM straight from grim: the VM has no Python, the Mac
    needs no PIL). Positions are layout pixels; the default region is the header's band. grim
    resamples a region that does not start on a whole pixel of the screen, which blurs what is
    counted: a region on whole pixels around the one asked for is taken, and cut to it here."""

    def __init__(self, x=0, y=0, w=None, h=STRIP_H):
        w = w if w is not None else layout_width()
        scale, n = grid()
        x, y = int(x), int(y)
        x0, y0 = x - x % n, y - y % n
        w0, h0 = -(-(x + w - x0) // n) * n, -(-(y + h - y0) // n) * n
        cmd = SESSION + "grim -t ppm -g '%d,%d %dx%d' -" % (x0, y0, w0, h0)
        raw = subprocess.run(["ssh", "-o", "BatchMode=yes", "nixos-vm", cmd], capture_output=True, timeout=60).stdout
        magic, pw, ph, _maxval = raw.split(None, 4)[:4]
        assert magic == b"P6", magic[:20]
        full_w, full_h = int(pw), int(ph)
        full = raw[len(raw) - full_w * full_h * 3:]
        left, top = round((x - x0) * scale), round((y - y0) * scale)
        self.w, self.h = min(round(w * scale), full_w - left), min(round(h * scale), full_h - top)
        self.px = b"".join(full[((top + r) * full_w + left) * 3:((top + r) * full_w + left + self.w) * 3] for r in range(self.h))
        self.k = self.w / w  # device pixels per layout pixel

    def count(self, rgb, x0=0, x1=None, tol=8):
        """Pixels within `tol` of a colour, between two x positions of the region."""
        a, b = int(x0 * self.k), int((x1 if x1 is not None else self.w / self.k) * self.k)
        n = 0
        for y in range(self.h):
            row = self.px[(y * self.w + a) * 3:(y * self.w + b) * 3]
            for i in range(0, len(row), 3):
                if abs(row[i] - rgb[0]) <= tol and abs(row[i + 1] - rgb[1]) <= tol and abs(row[i + 2] - rgb[2]) <= tol:
                    n += 1
        return n

    def commonest(self):
        """The colour most of the region wears."""
        seen = {}
        for i in range(0, len(self.px), 3):
            rgb = bytes(self.px[i:i + 3])
            seen[rgb] = seen.get(rgb, 0) + 1
        return tuple(max(seen, key=seen.get))

    def tally(self, test):
        """Pixels for which test(r, g, b) holds."""
        p = self.px
        return sum(1 for i in range(0, len(p), 3) if test(p[i], p[i + 1], p[i + 2]))

    def lines(self, rgb, tol=8, rows=True):
        """Rows (or columns) of the region that hold at least one pixel within `tol` of a colour."""
        near = lambda i: all(abs(self.px[i + c] - rgb[c]) <= tol for c in range(3))
        if rows:
            return sum(1 for y in range(self.h) if any(near((y * self.w + x) * 3) for x in range(self.w)))
        return sum(1 for x in range(self.w) if any(near((y * self.w + x) * 3) for y in range(self.h)))


Strip = Shot  # the header's band


def zones():
    return json.loads(shell("zones"))


def zone_x(z, name):
    """A zone's left and right edge on screen, layout pixels (the header sits at x 14)."""
    return 14 + z[name][0], 14 + z[name][0] + z[name][1]


class Display(unittest.TestCase):
    @unittest.skipIf(os.environ.get("ARTEMIS_SIZE") == "held", "the size is held for this run")
    def test_monitor_follows_the_window_at_scale_1_6(self):
        # Parallels "Best for Retina" offers the window's own pixel size as the preferred mode (first
        # in the DRM list). Drawing exactly that puts one VM pixel on one pixel of the Mac's display
        # at any window size (sharp). Scale 1.6: the maintainer's size, between 2 (macOS's own,
        # "too big") and the 3840x2400 frame shrunk into the window (about 1.3, "too small").
        m = json.loads(hyprctl("monitors -j"))[0]
        # A size the machine sets (artemis.display) comes first: a headless guest has no window.
        w, h = (int(n) for n in vm("cat /etc/artemis/display 2>/dev/null || head -1 /sys/class/drm/card*-Virtual-1/modes").strip().split("x"))
        # 1.6 = 8/5: Hyprland takes a scale only when the layout comes out in whole pixels (else it
        # silently picks another, 1.5 for a 2952x2154 window), so the mode is the window's size
        # rounded down to multiples of 8.
        self.assertEqual((m["width"], m["height"]), (w - w % 8, h - h % 8))
        self.assertAlmostEqual(m["scale"], 1.6, delta=0.01)


class Config(unittest.TestCase):
    def test_own_config_without_errors(self):
        self.assertEqual(hyprctl("configerrors").strip(), "")
        self.assertNotIn("autogenerated = true", vm("cat ~/.config/hypr/hyprland.lua"))

    def test_no_anime_wallpaper_or_logo(self):
        self.assertIn("int: 0", hyprctl("getoption misc:force_default_wallpaper"))
        self.assertRegex(hyprctl("getoption misc:disable_hyprland_logo"), r"(bool: true|int: 1)")


class Look(unittest.TestCase):
    """The Artemis palette (ArtemisRev2 src/views.ts): Cosmos base #1034a6, gold accent #e0b85c."""

    def test_a_window_is_told_by_a_hairline_and_a_plain_shadow(self):
        # No light round a window and nothing blurred behind it: an edge, and depth below it.
        self.assertIn("int: 1", hyprctl("getoption general:border_size"))
        self.assertIn("a9bdf7", hyprctl("getoption general:col.active_border").lower())
        for off in ("decoration:glow:enabled", "decoration:blur:enabled"):
            self.assertIn("false", hyprctl("getoption " + off), off)
        shade = hyprctl("getoption decoration:shadow:color").lower()
        self.assertRegex(shade, r"[0-9a-f]{2}000000")
        self.assertIn("[0, 10]", hyprctl("getoption decoration:shadow:offset"))

    def test_the_cursor_is_the_desktops_own(self):
        self.assertIn("Artemis", config("hypr/hyprland.lua"))
        self.assertEqual(vm("test -e /run/current-system/sw/share/icons/Artemis/cursors/default && printf yes"), "yes")
        # And it is the one drawn: the folded side of its arrow is mist, and no other cursor has that.
        # The files alone prove nothing: the compositor once read them and drew the default.
        was = workspace()
        self.addCleanup(workspace, was)
        workspace(SPARE)
        pointer(300, 420)
        time.sleep(0.6)
        raw = subprocess.run(["ssh", "-o", "BatchMode=yes", "nixos-vm", SESSION + "grim -c -t ppm -g '295,415 40x40' -"],
                             capture_output=True, timeout=60).stdout
        w, h = (int(n) for n in raw.split(None, 4)[1:3])
        px = raw[len(raw) - w * h * 3:]
        mist = sum(all(abs(px[i + j] - MIST[j]) <= 12 for j in range(3)) for i in range(0, len(px), 3))
        self.assertGreater(mist, 60)

    def test_angular_windows(self):
        self.assertIn("int: 0", hyprctl("getoption decoration:rounding"))

    def test_background_is_night(self):
        out = hyprctl("getoption misc:background_color")
        value = int(out.split("int:")[1].split()[0]) if "int:" in out else None
        self.assertEqual(value & 0xFFFFFF if value is not None else out, 0x0B1220)

    def test_console_fonts_installed(self):
        fams = vm("fc-list : family")
        for f in ("Montserrat", "Fira Code"):
            self.assertIn(f, fams)


class Layout(unittest.TestCase):
    def test_parallels_clipboard_helper_takes_no_tile(self):
        clients = json.loads(hyprctl("clients -j"))
        helper = [c for c in clients if c["title"] == "Parallels Shared Clipboard"]
        for c in helper:
            self.assertTrue(c["workspace"]["name"].startswith("special:"), c["workspace"])


class Terminal(unittest.TestCase):
    def test_foot_uses_the_same_launcher(self):
        self.assertEqual(vm('foot -C >/dev/null 2>&1 && printf ok'), 'ok')
        self.assertIn('artemis.bash', config('foot/foot.ini'))
        self.assertIn('alpha=1.0', config('foot/foot.ini'))

    def test_kitty_opens_with_the_artemis_launcher_and_a_working_prompt(self):
        was = workspace()
        self.addCleanup(workspace, was)
        workspace(SPARE)
        self.addCleanup(close_test_windows)
        c = window(open_window('Artemis'))
        x, y = c['at']
        # Night, not black (kitty.conf says why it could be).
        self.assertGreater(Shot(x + 4, y + 260, 120, 60).count((0x0B, 0x12, 0x20), tol=3), 5000)
        # Letter faces, box strokes and the viridian line under the wordmark.
        banner = Shot(x, y, min(650, c['size'][0]), 245)
        self.assertGreater(banner.count(GOLD, tol=12), 400)
        self.assertGreater(banner.count((0x5b, 0x7b, 0xe0), tol=16), 350)
        self.assertGreater(banner.count((0x8f, 0xcf, 0xb3), tol=24), 40)
        pointer(x + 120, y + 100, click=True)
        self.assertEqual(json.loads(hyprctl('activewindow -j')).get('address'), c['address'])
        typed('exit\n')
        time.sleep(1)
        self.assertIsNone(window(c['address']))

    def test_kitty_wears_the_console_palette(self):
        conf = config("kitty/kitty.conf")
        self.assertIn("font_family      Fira Code", conf)
        self.assertIn("background #0b1220", conf)
        self.assertIn("cursor #e0b85c", conf)
        self.assertIn("background_opacity 0.985", conf)


# --- Start (shell/Start.qml)
WHITE, BASE = (0xEE, 0xF3, 0xFF), (0x10, 0x34, 0xA6)
NEON = (0xFF, 0xFF, 0xFF)  # Theme.js neon: a lit tube's core
FIRST_TOOL = {"defense": "signals", "offense": "hosts", "office": "mail", "system": "terminal"}


def start_layer():
    """The Start panel's place on screen (x, y, w, h in layout pixels), or None while unmapped."""
    m = re.search(r"xywh: (\d+) (\d+) (\d+) (\d+), a: [\d.]+, namespace: artemis-start,", layers())
    return tuple(int(n) for n in m.groups()) if m else None


def start_state():
    return json.loads(shell("read"))["start"]


def start_spot(key):
    """Where something in the panel is on screen: a group, a tool, a suggestion."""
    x, y, _, _ = start_layer()
    sx, sy = (int(n) for n in shell("spot", key).split())
    return x + sx, y + sy


def typed(text):
    vm(SESSION + "wlrctl keyboard type '%s'" % text)


def escape():
    vm(SESSION + "wlrctl keyboard type \"$(printf '\\033')\"")


class Shell(unittest.TestCase):
    def test_the_shell_is_the_systems_and_runs_once(self):
        self.assertEqual(vm("command -v quickshell").strip(), "/run/current-system/sw/bin/quickshell")
        running = vm("pgrep -af '^[^ ]*quickshell[^ ]* '").strip().splitlines()
        self.assertEqual(len(running), 1, running)
        self.assertIn("-c artemis", running[0])
        self.assertTrue(vm("readlink /proc/%s/exe" % running[0].split()[0]).startswith("/nix/store/"))
        self.assertIn("namespace: artemis-header,", layers())

    def test_it_starts_with_the_session_and_survives_a_reload(self):
        self.assertTrue("start-shell.sh" in config("hypr/hyprland.lua"), "hyprland.lua does not start the shell")
        before = vm("pgrep -f '^[^ ]*quickshell[^ ]* '").strip()
        # follow-window.sh reloads Hyprland whenever the Parallels window is resized.
        hyprctl("reload > /dev/null; sleep 1.5")
        self.assertEqual(vm("pgrep -f '^[^ ]*quickshell[^ ]* '").strip(), before)
        self.assertNotEqual(before, "")

    def test_the_shells_log_is_clean(self):
        # But for one line that is not of the shell's making: a window that closes while the
        # rail shows its picture ends that picture as a failure (shell/RailPreview.qml).
        self.assertEqual(vm("grep -E 'WARN|ERROR|rror:' ~/.cache/artemis-shell.log | grep -v 'Ending recording due to screencopy failure'"
                            # Qt introduces itself to the portal twice when both start with the session.
                            " | grep -v 'Failed to register with host portal' | grep -v \"name 'org.freedesktop.portal.Desktop' had owner\"").strip(), "")


class Header(unittest.TestCase):
    """The estate's instrument strip, on the emulated world held at a minute of its scenario."""

    def setUp(self):
        shell("width", 0)
        park()

    @classmethod
    def tearDownClass(cls):
        shell("width", 0)
        park()
        if "namespace: artemis-start," in layers():
            shell("start")
        shell("play", 1)

    def hold(self, minute):
        shell("minute", minute)
        time.sleep(1.3)  # the word deciphers (0.4 s) and the colours move (0.9 s)

    def test_start_opens_and_closes_under_the_pointer(self):
        self.assertNotIn("namespace: artemis-start,", layers())
        a, b = zone_x(zones(), "start")
        pointer((a + b) // 2, 23, click=True)
        time.sleep(0.6)
        self.assertIn("namespace: artemis-start,", layers())
        pointer((a + b) // 2, 23, click=True)
        time.sleep(0.6)
        self.assertNotIn("namespace: artemis-start,", layers())

    def test_start_says_cyber_defense_on_a_real_machine_too(self):
        shell("local")
        try:
            for width in (1280, 0):
                with self.subTest(width=width):
                    shell("width", width)
                    time.sleep(1.2)
                    z = zones()
                    self.assertEqual(z["compact"], 0)
                    self.assertTrue(z["badge"])
                    self.assertGreater(z["start"][1], 280)  # the mark and ARTEMIS alone take about 170
        finally:
            shell("width", 0)

    def test_the_condition_follows_the_scenario_in_colour_and_place(self):
        for level, minute in enumerate(LEVEL_MINUTES):
            with self.subTest(level=level):
                self.hold(minute)
                self.assertEqual(json.loads(shell("read"))["level"], level)
                strip = Strip()
                a, b = zone_x(zones(), "condition")
                # Five pips, lit up to the level: each a solid 5 x 12 or more of the level's colour.
                pip = 5 * 12 * strip.k * strip.k
                lit = strip.count(TONES[level], a, b)
                self.assertGreater(lit, 0.8 * pip * (level + 1))
                for other, tone in enumerate(TONES):
                    if abs(other - level) > 1:  # neighbours on the ladder share antialiased edges
                        self.assertLess(strip.count(tone, a, b), 0.2 * pip, "level %d shows level %d's colour" % (level, other))

    def test_nothing_is_gold_while_the_estate_is_calm(self):
        # Gold is kept for what needs the operator (a detection, Artemis waiting, the alert level).
        self.hold(CALM)
        self.assertEqual(Strip().count(GOLD, tol=12), 0)

    def test_artemis_waiting_on_the_operator_is_gold_with_a_count(self):
        self.hold(DEVELOPING)
        state = json.loads(shell("read"))
        self.assertEqual((state["artemis"], state["waiting"]), ("waiting", 1))
        strip = Strip()
        a, b = zone_x(zones(), "artemis")
        self.assertGreater(strip.count(GOLD, a, b), 0.6 * 18 * 18 * strip.k * strip.k)  # the count's box

    def test_it_fits_from_1280_to_2560_and_gives_nothing_up_at_the_working_width(self):
        self.hold(DEVELOPING)  # Artemis's cell at its widest
        order = ["start", "condition", "readouts", "pulse", "artemis", "watch", "system", "clock"]
        for width in (1280, 1845, 2560):  # the sample strip; this machine's is far shorter
            with self.subTest(width=width):
                shell("width", width)
                time.sleep(0.7)
                z = zones()
                self.assertLessEqual(z["need"], z["avail"])
                end = 0
                for name in order:
                    if z[name] is None:
                        continue
                    self.assertGreaterEqual(z[name][0], end, name)
                    end = z[name][0] + z[name][1]
                self.assertLessEqual(end, z["avail"])
                for essential in ("start", "condition", "readouts", "artemis", "system", "clock"):
                    self.assertIsNotNone(z[essential], essential)
                if width >= 2560:
                    self.assertEqual(z["compact"], 0)
        shell("local")
        for width in (900, 1280):
            with self.subTest(local=width):
                shell("width", width)
                time.sleep(0.9)
                z = zones()
                self.assertEqual(z["badge"], width >= 1280)  # narrower than any screen, the words go first
                self.assertLessEqual(z["compact"], 0 if z["badge"] else 3)
                self.assertLessEqual(z["need"], z["avail"])
                self.assertEqual([k for k in ("readouts", "artemis", "watch") if z[k]], [])
                self.assertEqual([k for k in ("start", "condition", "system", "clock") if not z[k]], [])

    def test_the_clock_turns_to_the_machines_own_time_under_the_pointer(self):
        self.hold(DEVELOPING)  # 10:21 UTC on 13 DEC
        sign, hours, minutes = re.match(r"([+-])(\d\d)(\d\d)", vm("date +%z")).groups()
        offset = (int(hours) * 60 + int(minutes)) * (1 if sign == "+" else -1)
        local = (10 * 60 + 21 + offset) % (24 * 60)
        zone = vm("date +%Z").strip()
        clock = json.loads(shell("read"))["clock"]
        self.assertEqual((clock["shown"], clock["text"]), ("utc", "13 DEC // 10:21 UTC"))
        a, b = zone_x(zones(), "clock")
        pointer((a + b) // 2, 23)
        time.sleep(0.5)
        clock = json.loads(shell("read"))["clock"]
        self.assertEqual(clock["shown"], "local")
        self.assertRegex(clock["text"], r"^1[234] DEC // %02d:%02d %s$" % (local // 60, local % 60, zone))
        self.assertEqual(zones()["clock"], [a - 14, b - a])  # nothing in the strip moved
        park()
        time.sleep(0.5)
        self.assertEqual(json.loads(shell("read"))["clock"]["shown"], "utc")

    def test_sys_unfolds_processor_memory_and_network_under_the_pointer(self):
        self.hold(DEVELOPING)
        # With something unread the bell carries a number: the strip at its fullest.
        vm(SESSION + "notify-send -t 4000 'Artemis check' 'unread'")
        # Measured again with this minute's figures, whatever the strip carried before.
        shell("width", 1280)
        time.sleep(0.7)
        shell("width", 0)
        time.sleep(0.9)
        self.assertLessEqual(zones()["need"], zones()["avail"])
        state = json.loads(shell("read"))
        self.assertFalse(state["sys"]["open"])
        # The original gate assumed fixed, simulated integer Mb/s. Check the same
        # three rows against the local source, including a covered workspace.
        # Under a window the readings come every ten seconds, and a rate needs two of them.
        for _ in [0]:
            for _ in range(24 if state["glass"]["live"] else 60):
                if all('—' not in row for row in state['sys']['rows']):
                    break
                time.sleep(0.5)
                state = json.loads(shell('read'))
            self.assertEqual(state['sys']['status'], 'LOCAL')
            self.assertRegex(state['sys']['utc'], r'^\d\d:\d\d:\d\d UTC$')
            cpu, ram, net = state['sys']['rows']
            self.assertRegex(cpu, r'^CPU \d+%$')
            if state['glass']['live']:
                self.assertEqual(cpu, 'CPU %d%%' % state['glass']['processor'])
            self.assertRegex(ram, r'^RAM \d+%$')
            rate = r'\d+(?:\.\d+)? [KMG]?b/s'
            self.assertRegex(net, '^NET ↓' + rate + ' ↑' + rate + '$')
        self.assertNotIn("namespace: artemis-sys,", layers())
        gold = Strip().count(GOLD, tol=12)  # Artemis waiting, the detections on the pulse
        _, right = zone_x(zones(), "system")
        pointer(right - 12, 23)
        time.sleep(0.6)
        # The figures hang under the cell as a panel of their own: nothing in the strip is covered
        # (unfolded inside the strip they hid the count of what waits on the operator).
        self.assertTrue(json.loads(shell("read"))["sys"]["open"])
        self.assertIn("namespace: artemis-sys,", layers())
        self.assertGreater(Strip().count(GOLD, tol=12), 0.95 * gold)
        park()
        time.sleep(0.6)
        self.assertFalse(json.loads(shell("read"))["sys"]["open"])
        self.assertNotIn("namespace: artemis-sys,", layers())


class Start(unittest.TestCase):
    """The panel the Start button opens, on the emulated world."""

    def setUp(self):
        park()
        self.shut()
        shell("minute", DEVELOPING)

    @classmethod
    def tearDownClass(cls):
        park()
        cls.shut()
        shell("play", 1)

    @staticmethod
    def shut():
        if start_state()["open"]:
            shell("start")
            time.sleep(0.5)

    def open(self):
        shell("start")
        time.sleep(0.8)

    def test_tool_key_and_background_note_give_way_to_a_description(self):
        shell('minute', CALM)
        self.open()
        x, y, w, h = start_layer()
        key = Shot(x + 232, y + h - 70, 12, 14)
        self.assertGreater(key.count(MIST, tol=28), 20)
        note = lambda: Shot(x + w - 180, y + h - 76, 160, 23).tally(
            lambda r, g, b: g > 75 and b > 110)
        self.assertGreater(note(), 150)
        pointer(*start_spot('tool:signals'))
        time.sleep(0.3)
        self.assertLess(note(), 50)

    def test_it_unfolds_under_the_start_button_with_its_band(self):
        self.open()
        x, y, w, h = start_layer()
        self.assertEqual(x, 14)  # under the header's left edge, where the button is
        self.assertTrue(44 <= y <= 52, y)
        self.assertEqual(start_state()["band"], "ARTEMIS OS")
        band = Shot(x, y, 40, h)
        self.assertGreater(band.count(WHITE, tol=14), 400)  # its letters
        foot = Shot(x, y + h - 14, 40, 12)  # the estate's blue, deepest at the foot, under the words
        self.assertGreater(foot.count(BASE, tol=30), 0.7 * foot.w * foot.h)

    def test_the_band_reads_in_white_neon(self):
        self.open()
        x, y, w, h = start_layer()
        words = Shot(x, y + h - 330, 40, 320)  # ARTEMIS OS, read from the bottom up
        # A white core in both words (OS was the estate's light blue), and a halo around them: lit
        # haze between the letters' white and the band's blue (1,885 such pixels before the neon).
        self.assertGreater(words.count(NEON, tol=6), 900)
        self.assertLess(words.count((0x7B, 0x98, 0xF0), tol=12), 60)
        haze = words.tally(lambda r, g, b: 90 <= g <= 215)
        self.assertGreater(haze, 3000)  # a visible halo above the unlit band
        self.assertLess(haze, 7000)     # the original glow flooded over 9,000 pixels

    def test_the_band_and_top_rule_are_quieter_than_the_neon_wordmark(self):
        self.open()
        x, y, w, h = start_layer()
        edge = Shot(x + 37, y + 140, 6, 300)
        self.assertLess(edge.lines(NEON, tol=30), 0.05 * edge.h)
        self.assertGreater(edge.lines((65, 85, 151), tol=34), 0.9 * edge.h)
        top = Shot(x + 60, y, 240, 5)
        self.assertLess(top.lines(NEON, tol=30, rows=False), 0.05 * top.w)
        # Subtle: the lists stay on their night ground (Theme.js bg2), no haze over them.
        pane = Shot(x + 40 + 174 + 4, y + 190, w - 40 - 174 - 8, 330)
        self.assertGreater(pane.count((0x04, 0x0B, 0x26), tol=6), 0.5 * pane.w * pane.h)

    def test_it_fits_a_1280_by_800_screen(self):
        w, h = start_state()["size"]
        self.assertLessEqual(14 + w, 1280 - 14)
        self.assertLessEqual(51 + h, 800 - 20)

    def test_each_group_shows_its_tools(self):
        self.open()
        x, y, w, h = start_layer()
        for group, first in FIRST_TOOL.items():
            pointer(*start_spot("group:" + group))
            time.sleep(0.5)
            self.assertEqual(start_state()["group"], group)
            tx, ty = start_spot("tool:" + first)
            self.assertTrue(x < tx < x + w and y < ty < y + h, (group, tx, ty))

    def test_each_group_wears_its_own_hue_on_a_night_ground(self):
        # Theme.js `groups`: the console's blue and viridian, cinnabar red for offense (the
        # maintainer's colour for it) and steel, their `sky` step.
        sky = {"defense": (0x7B, 0x98, 0xF0), "offense": (0xE0, 0x56, 0x5F), "office": (0x43, 0xB4, 0x8A), "system": (0xA5, 0xAF, 0xC3)}
        shell("minute", CALM)  # nothing gold on screen to sit beside the amber
        self.open()
        x, y, w, h = start_layer()
        for group in FIRST_TOOL:
            with self.subTest(group=group):
                pointer(*start_spot("group:" + group))
                time.sleep(0.5)
                park()
                time.sleep(0.3)
                pane = Shot(x + 40 + 174 + 4, y + 190, w - 40 - 174 - 8, 330)  # the tools, under the pane's title
                self.assertGreater(pane.count(sky[group], tol=10), 500)  # its icons
                for other in ("defense", "offense", "office"):  # steel is too near white text's soft edges to count
                    if other != group:
                        self.assertLess(pane.count(sky[other], tol=10), 60, "%s shows %s's hue" % (group, other))
                # The ground: night (Theme.js bg2), not the estate's blue.
                self.assertGreater(pane.count((0x04, 0x0B, 0x26), tol=6), 0.5 * pane.w * pane.h)

    def test_choosing_a_tool_closes_it_and_reports_the_choice(self):
        self.open()
        pointer(*start_spot("group:defense"))
        time.sleep(0.5)
        pointer(*start_spot("tool:packets"), click=True)
        time.sleep(0.6)
        self.assertIsNone(start_layer())
        self.assertEqual(start_state()["chosen"], "packets")

    def test_escape_and_a_click_elsewhere_close_it(self):
        self.open()
        escape()
        time.sleep(0.6)
        self.assertIsNone(start_layer())
        self.open()
        pointer(layout_width() - 300, 700, click=True)
        time.sleep(0.6)
        self.assertIsNone(start_layer())
        self.assertEqual(start_state()["chosen"], "")

    def test_typing_searches_the_tools_the_estate_and_the_cases(self):
        self.open()
        typed("okafor")
        time.sleep(0.5)
        state = start_state()
        self.assertEqual(state["query"], "okafor")
        self.assertEqual(state["assets"][0], "ID-0031")
        self.assertEqual(state["cases"], ["CASE-0419"])
        escape()  # with something typed, Escape clears the field first
        time.sleep(0.4)
        self.assertEqual((start_state()["query"], start_state()["open"]), ("", True))
        typed("pack")
        time.sleep(0.5)
        self.assertEqual(start_state()["tools"][0], "packets")

    def test_artemis_suggests_what_the_moment_needs(self):
        shell("minute", CALM)
        self.open()
        self.assertEqual(start_state()["suggestions"], ["exposure", "endpoints", "cases"])
        self.assertEqual(Shot(*start_layer()).count(GOLD, tol=12), 0)  # nothing asks for the operator
        shell("minute", DEVELOPING)
        time.sleep(0.6)
        self.assertEqual(start_state()["suggestions"][0], "containment")
        sx, sy = start_spot("suggestion:0")
        self.assertGreater(Shot(sx - 100, sy - 18, 200, 36).count(GOLD, tol=12), 200)  # its chip is gold


# --- The Glass (shell/Glass.qml): the desktop itself, under every window
# Leave the operator's windows where they are, even if a previous spare is in use.
def spare_pair():
    occupied = {c['workspace'].get('id') for c in json.loads(hyprctl('clients -j'))}
    return next(n for n in range(91, 200, 2) if n not in occupied and n - 1 not in occupied)


SPARE = spare_pair()


def glass():
    return json.loads(shell("read"))["glass"]


def glass_spot(key):
    """Where something on the Glass is on screen: a process, a door, an application, an action."""
    return tuple(int(n) for n in shell("glassSpot", key).split())


def workspace(n=None):
    """The active workspace's id; with a number, go there first."""
    if n is not None:
        hyprctl("dispatch 'hl.dsp.focus({workspace = %d})' > /dev/null; sleep 0.7" % n)
    return json.loads(hyprctl("activeworkspace -j"))["id"]


def shell_cpu(seconds):
    """Percent of one core the shell's process used over a while."""
    out = vm("p=$(pgrep -f '^[^ ]*quickshell[^ ]* '); a=$(awk '{print $14+$15}' /proc/$p/stat); sleep %d; "
             "b=$(awk '{print $14+$15}' /proc/$p/stat); echo $((b - a)) $(getconf CLK_TCK)" % seconds)
    ticks, hz = (int(n) for n in out.split())
    return 100.0 * ticks / hz / seconds


def collectors():
    """How many of the Glass's collectors run (shell/collect.sh)."""
    return int(vm("pgrep -f '^[^ ]*bash [^ ]*collect.sh' | wc -l"))


def first_lit_row(x, y, reach=16):
    """The topmost row, in layout pixels, of a lit line in the column at x near y."""
    strip = Shot(x - 2, y - reach, 4, 2 * reach)
    for row in range(strip.h):
        px = strip.px[row * strip.w * 3:(row + 1) * strip.w * 3]
        if any(px[i + 1] > 80 and px[i + 2] > 120 for i in range(0, len(px), 3)):
            return y - reach + row / strip.k
    return None


class Glass(unittest.TestCase):
    """The desktop itself: this machine on a curved glass, read from the machine's own figures
    and seen on an empty workspace."""

    @classmethod
    def setUpClass(cls):
        cls.home = workspace()
        workspace(SPARE)
        shell("minute", CALM)  # the header above it asks for nothing
        shell("glassMode", "simulation")  # the machine view: the figures are asked for, not met
        for _ in range(12):  # two snapshots, so there are rates to show
            if glass().get("snapshots", 0) >= 2:
                break
            time.sleep(1)

    @classmethod
    def tearDownClass(cls):
        shell("glassSize", 0, 0)
        shell("glassDry", "false")
        shell("still", "false")
        shell("glassMode", "desk")
        shell("local")
        workspace(cls.home)
        park()

    def setUp(self):
        shell("glassSize", 0, 0)
        shell("glassMode", "simulation")
        shell("still", "true")  # the hologram's slow swing held, so places on screen stay put
        pointer(30, 1300)       # off the hologram and the wings

    def test_the_centre_plays_a_simulated_exchange_and_keeps_the_process_view(self):
        shell("glassSize", 1280, 800)
        time.sleep(0.5)
        self.assertEqual(glass().get("mode"), "simulation")
        try:
            for topic in ("processor", "uptime", "memory"):
                pointer(*glass_spot("centre:" + topic), click=True)
                a = glass()["dialogue"]
                self.assertEqual((a["topic"], a["route"]), (topic, "prompt"))
                self.assertTrue(a["question"].endswith("?"))
            x, y, w, h = glass()["hologram"]
            # A light-bearing mesh in the middle, not just the caption or the bezel.
            self.assertGreater(Shot(x + w // 2 - 90, y + h // 2 - 90, 180, 180).tally(
                lambda r, g, b: b > 150 and g > 100), 800)
            shell("still", "false")
            routes = []
            deadline = time.monotonic() + 18
            while time.monotonic() < deadline:
                d = glass()["dialogue"]
                if d["topic"] != "memory":
                    self.assertEqual(d["topic"], "processor")
                    break
                if not routes or d["route"] != routes[-1]:
                    routes.append(d["route"])
                if d["route"] == "complete":
                    self.assertIn(a["result"], d["answer"])
                time.sleep(0.35)
            else:
                self.fail("the next question never started")
            self.assertEqual(routes, ["prompt", "context", "query", "result", "reply", "complete"])
            pointer(*glass_spot("centre:processes"), click=True)
            self.assertEqual(glass()["mode"], "processes")
            pointer(*glass_spot("centre:simulation"), click=True)
            self.assertEqual(glass()["mode"], "simulation")
        finally:
            shell("glassMode", "simulation")

    def test_the_wings_give_figures_weight_and_session_controls_their_own_row(self):
        shell("glassSize", 1280, 800)
        time.sleep(0.6)
        # Bright pixels in the processor percentage, at the inner end of its sloping rule.
        self.assertGreater(Shot(259, 153, 42, 34).count(WHITE, tol=40), 50)
        points = [glass_spot('action:' + key) for key in ('signout', 'restart', 'shutdown')]
        self.assertTrue(points[0][0] < points[1][0] < points[2][0], points)
        self.assertLess(max(y for x, y in points) - min(y for x, y in points), 12)
        self.assertGreater(points[0][1] - glass_spot('action:monitor')[1], 34)

    def test_the_desktop_offers_work_one_sentence_and_applications_only(self):
        shell("glassMode", "desk")
        time.sleep(0.6)
        g = glass()
        self.assertIn(g["mode"], ("desk", "work"))
        for key in ["desk:app:" + a for a in g["apps"]] + ["allApps:desk", "centre:processes:desk", "attention"]:
            with self.subTest(key=key):
                pointer(*glass_spot(key))
                time.sleep(0.3)
                self.assertEqual(glass()["hot"], key)
        # Nothing of the machine view answers from under it.
        x, y = glass_spot("centre:processes:desk")
        pointer(x, y, click=True)
        time.sleep(0.4)
        self.assertEqual(glass()["mode"], "processes")

    def test_it_is_the_background_of_the_whole_screen(self):
        m = json.loads(hyprctl("monitors -j"))[0]
        w, h = round(m["width"] / m["scale"]), round(m["height"] / m["scale"])
        background = layers().split("Layer level 1")[0]  # level 0, the background, is listed first
        self.assertRegex(background, r"xywh: 0 0 %d %d, a: [\d.]+, namespace: artemis-glass," % (w, h))

    def test_it_shows_this_machine_and_no_other(self):
        g = glass()
        self.assertTrue(g["ready"])
        self.assertEqual(g["host"], vm("hostname").strip().upper())
        self.assertEqual(g["cores"], int(vm("nproc")))
        self.assertEqual(g["memoryKb"], int(vm("awk '/^MemTotal/ {print $2}' /proc/meminfo")))
        listening = set()
        for line in vm("ss -Hltnu").splitlines():
            f = line.split()
            listening.add("%s/%s" % (f[0], f[4].rsplit(":", 1)[1]))
        self.assertEqual(set(g["doors"]), listening)
        # Processes outside the kernel's own threads; a few come and go between the two readings.
        running = int(vm("ps -e -o pid=,ppid= | awk '$1 != 2 && $2 != 2' | wc -l"))
        self.assertLess(abs(g["processes"] - running), 10, (g["processes"], running))
        self.assertGreaterEqual(g["sessions"], 1)

    def test_who_is_connected_stands_beyond_the_door_they_came_through(self):
        shell("glassMode", "processes")
        self.addCleanup(shell, "glassMode", "simulation")
        # A connection held open through the SSH door for a few snapshots: it is counted and called out.
        held = subprocess.Popen(["ssh", "-o", "BatchMode=yes", "nixos-vm", "sleep 7"])
        try:
            time.sleep(5)
            g = glass()
            self.assertGreaterEqual(g["peers"], 1)
            self.assertIn("tcp/22", g["callouts"])
            peer = [c for c in g["callouts"] if c.endswith(">22")]
            self.assertTrue(peer, g["callouts"])
            (dx, dy), (px, py) = glass_spot("tcp/22"), glass_spot(peer[0])
            hx, hy, hw, hh = g["hologram"]
            self.assertTrue(hx < px < hx + hw and hy < py < hy + hh, (px, py))
            self.assertGreater(Shot(dx - 12, dy - 12, 24, 24).count((0xD8, 0xA2, 0x39), tol=40), 20)  # the door, in orpiment
        finally:
            held.wait()

    def test_its_figures_move_with_the_machine(self):
        before = glass()
        # One core kept busy for a while: the processor's figure rises and the process leads.
        vm("nohup timeout 9 sh -c 'while :; do :; done' > /dev/null 2>&1 &")
        time.sleep(7)
        g = glass()
        self.assertGreater(g["processor"], 0.7 * 100 / g["cores"])
        self.assertIn("sh", g["top"][:2])
        self.assertGreaterEqual(g["snapshots"], before["snapshots"] + 2)
        time.sleep(3)

    def test_simulation_has_a_luminous_centre_and_selected_keys_change_topic(self):
        shell('glassMode', 'simulation')
        shell('glassMode', 'uptime')
        time.sleep(0.5)
        x, y, w, h = glass()['hologram']
        heart = Shot(x + w // 2 - 6, y + h // 2 - 6, 12, 12)
        self.assertGreater(heart.tally(lambda r, g, b: g > 220 and b > 228), heart.w * heart.h / 4)

        def blue(key):
            x, y = glass_spot('centre:' + key)
            # Compare the glass below the letters; different words have different ink.
            k = glass()['scale']
            sample = Shot(x - round(35 * k), y + round(8 * k), round(70 * k), max(1, round(2 * k)))
            return sample.tally(lambda r, g, b: b > 82 and g > 47 and g > r + 18) / (sample.w * sample.h)

        self.assertGreater(blue('simulation'), blue('processes') + 0.35)
        self.assertGreater(blue('uptime'), blue('memory') + 0.35)
        pointer(*glass_spot('centre:memory'), click=True)
        pointer(30, 300)
        self.assertGreater(blue('memory'), blue('uptime') + 0.35)

    def test_the_glass_is_curved(self):
        # Its top edge sags toward a notch at the centre: lower in the middle than over a wing.
        g = glass()
        (nx, ny), (sx, sy) = g["notch"], g["sag"]
        # The mode key's lower border is eight stage units above the notch.
        # Sample only the gap and the bezel, not the button (170 vs 184 at 1960).
        notch, sag = first_lit_row(nx, ny, reach=5), first_lit_row(sx, sy)
        self.assertIsNotNone(notch)
        self.assertIsNotNone(sag)
        self.assertLess(abs(notch - ny), 3)
        self.assertLess(abs(sag - sy), 3)
        self.assertGreater(notch - sag, 25 * g["scale"])
        # And its sides bow outward: wider at the horizon than at its corners.
        x0, y0, x1, y1 = g["bezel"]
        self.assertGreater(g["corner"][0] - x0, 60 * g["scale"])

    def test_the_wings_hold_the_machine_and_what_is_at_hand(self):
        g = glass()
        # Follow the stage scale and vertical stretch. At 3200 x 1800 a fixed
        # 240 x 600 box misses the right wing's figures entirely.
        dx = round(120 * g['scale'])
        dy = round(0.54 * g['hologram'][3])
        for wing in ("wing:left", "wing:right"):
            x, y = glass_spot(wing)
            self.assertGreater(Shot(x - dx, y - dy, 2 * dx, 2 * dy).count(WHITE, tol=16), 80, wing)
        self.assertEqual(g["actions"], ["capture", "journal", "monitor", "sockets", "signout", "restart", "shutdown"])
        installed = vm("ls /run/current-system/sw/share/applications")
        for app in g["apps"]:
            self.assertIn(app + ".desktop", installed)
        self.assertIn("kitty", g["apps"])

    def test_what_is_under_the_pointer_is_what_is_drawn_there(self):
        # The wings are drawn in perspective; Qt's own hit-testing took one application for
        # another there. Every application and action answers at the place it is drawn.
        g = glass()
        for key in ["app:" + a for a in g["apps"]] + ["action:" + a for a in g["actions"]]:
            with self.subTest(key=key):
                pointer(*glass_spot(key))
                time.sleep(0.3)
                self.assertEqual(glass()["hot"], key)
        pointer(30, 1300)
        time.sleep(0.3)
        self.assertEqual(glass()["hot"], "")

    def test_an_application_opens_from_the_glass(self):
        before = {c["address"] for c in json.loads(hyprctl("clients -j"))}
        pointer(*glass_spot("app:kitty"), click=True)
        new = []
        try:
            for _ in range(12):
                new = [c for c in json.loads(hyprctl("clients -j")) if c["address"] not in before]
                if new:
                    break
                time.sleep(0.5)
            self.assertEqual([c["class"] for c in new], ["kitty"])
            self.assertEqual(new[0]["workspace"]["id"], SPARE)
            time.sleep(0.8)
            g = glass()
            self.assertEqual(g["opened"], "kitty")
            # It gets the session's surroundings, not the shell's own: the palette for Qt programs,
            # and neither the shell's scale nor its import path.
            env = dict(l.split("=", 1) for l in vm("tr '\\0' '\\n' < /proc/%d/environ" % new[0]["pid"]).splitlines() if "=" in l)
            self.assertEqual(env.get("QT_QPA_PLATFORMTHEME"), "qt5ct")
            self.assertEqual([k for k in ("QT_SCALE_FACTOR", "QML_IMPORT_PATH") if k in env], [])
            self.assertFalse(g["live"], "the window it opened is over the Glass and it still moves")
        finally:
            for c in new:  # closed as the operator would: kitty does not always go on a plain kill
                hyprctl("dispatch 'hl.dsp.window.close({window = \"pid:%d\"})' > /dev/null" % c["pid"])
            time.sleep(1.2)
        self.assertTrue(glass()["live"])

    def test_capture_keeps_a_picture_of_the_screen(self):
        def pictures():
            return int(vm("ls $HOME/Pictures/Artemis 2>/dev/null | wc -l"))
        before = pictures()
        pointer(*glass_spot("action:capture"), click=True)
        time.sleep(1.8)
        after = pictures()
        if after > before:  # the check's own picture is not kept
            vm('cd $HOME/Pictures/Artemis && rm -f "$(ls -t | head -1)"')
        self.assertEqual(after, before + 1)
        self.assertEqual(glass()["done"], "capture")

    def test_ending_the_session_asks_twice(self):
        shell("glassDry", "true")  # what would end the session is recorded here, not run
        for action in ("signout", "restart", "shutdown"):
            with self.subTest(action=action):
                x, y = glass_spot("action:" + action)
                pointer(x, y, click=True)
                time.sleep(0.5)
                g = glass()
                self.assertEqual(g["armed"], action)   # one press arms it, in gold, and runs nothing
                self.assertNotEqual(g["done"], action)
                pointer(30, 1300)
                time.sleep(0.4)
                self.assertGreater(Shot(x - 70, y - 14, 140, 28).count(GOLD, tol=12), 60)
                time.sleep(4)                           # left alone, it stands down
                self.assertEqual(glass()["armed"], "")
                pointer(x, y, click=True)
                time.sleep(0.4)
                vm(SESSION + "wlrctl pointer click left")
                time.sleep(0.5)
                g = glass()
                self.assertEqual((g["armed"], g["done"]), ("", action))  # the second press is the order

    def test_nothing_is_gold_unless_something_needs_the_operator(self):
        g = glass()
        x0, y0, x1, y1 = g["bezel"]
        x0, x1 = max(0, x0), min(layout_width(), x1)
        seen = Shot(x0, y0, x1 - x0, y1 - y0)
        if g["attention"]:
            self.assertGreater(seen.count(GOLD, tol=10), 30, g["attention"])
        else:
            # Closely: the orpiment rule under NETWORK, drawn at a slope, passes within 10 of gold
            # (7 to 28 pixels measured as the glass swings); within 6 nothing does.
            self.assertLess(seen.count(GOLD, tol=6), 12)

    def test_pointing_at_a_process_names_it(self):
        shell("glassMode", "processes")
        self.addCleanup(shell, "glassMode", "simulation")
        time.sleep(0.5)
        x, y = glass_spot("pid:1")
        hx, hy, hw, hh = glass()["hologram"]
        self.assertTrue(hx < x < hx + hw and hy < y < hy + hh, (x, y))
        pointer(x, y)
        time.sleep(0.8)
        self.assertEqual(glass()["pointed"], "pid:1")
        self.assertGreater(Shot(x, y - 90, 260, 90).count(WHITE, tol=16), 60)  # its name, beside it

    def test_it_lives_on_an_empty_workspace_and_rests_under_a_window(self):
        shell("still", "false")
        time.sleep(1)
        a = glass()
        time.sleep(2)
        b = glass()
        self.assertTrue(b["live"])
        self.assertGreater(b["frames"] - a["frames"], 40)  # it steps 30 times a second
        self.assertEqual(collectors(), 1)
        hyprctl("dispatch 'hl.dsp.exec_cmd(\"kitty --class artemis-test-cover\")' > /dev/null; sleep 2.5")
        try:
            a = glass()
            self.assertFalse(a["live"], "a window is over the Glass and it still moves")
            cpu = shell_cpu(3)
            b = glass()
            self.assertEqual(b["frames"], a["frames"])
            # The header's watch goes on at a slow, light pace: one collector, never the two.
            self.assertEqual(collectors(), 1)
            self.assertIn("10 light", vm("pgrep -af '[c]ollect.sh'"))
            self.assertLess(cpu, 4.0)
        finally:
            vm("pkill -f '^[^ ]*kitty --class artemis-test-cover'; sleep 1")
        self.assertTrue(glass()["live"])

    def test_it_fits_a_1280_by_800_screen(self):
        shell("glassSize", 1280, 800)
        time.sleep(1)
        g = glass()
        x0, y0, x1, y1 = g["bezel"]
        self.assertTrue(0 <= x0 and x1 <= 1280 and STRIP_H - 8 <= y0 and y1 <= 800, g["bezel"])
        hx, hy, hw, hh = g["hologram"]
        self.assertTrue(x0 < hx and hx + hw < x1 and y0 < hy and hy + hh < y1, g["hologram"])
        for key in ("wing:left", "wing:right", "app:kitty", "action:shutdown"):
            x, y = glass_spot(key)
            self.assertTrue(x0 < x < x1 and y0 < y < y1, (key, x, y))
            self.assertTrue(x < hx or x > hx + hw, (key, x))  # beside the hologram, not over it


# --- Windows: a title bar with its marks on every window (the hyprbars plugin, styled in
# --- home/hypr/artemis.lua), minimise and its company (home/hypr/windows.lua), and the rail at
# --- the bottom of the screen (shell/Rail.qml on shell/world/windows.mjs).
TEST_WINDOW = "artemis-test-window"
BAR = 30                       # a title bar's height
MIST = (0xA9, 0xBD, 0xF7)
STEEL = (0xA5, 0xAF, 0xC3)     # its marks
HELD = "special:minimized"     # where minimised windows wait


def clients():
    return json.loads(hyprctl("clients -j"))


def window(address):
    return next((c for c in clients() if c["address"] == address), None)


PAINT = "#1f6f5c"              # a ground no part of the desktop wears, for a window that must be told apart


def open_window(title, on=SPARE, painted=False):
    """A terminal of the checks' own on a workspace; its address once it is there."""
    before = {c["address"] for c in clients()}
    paint = " -o background=%s -o background_opacity=1" % PAINT if painted else ""
    hyprctl("dispatch 'hl.dsp.exec_cmd(\"kitty --class %s --title %s%s\", { workspace = \"%d silent\" })' > /dev/null" % (TEST_WINDOW, title, paint, on))
    for _ in range(25):
        new = [c for c in clients() if c["address"] not in before and c["class"] == TEST_WINDOW]
        if new:
            time.sleep(0.6)  # let the opening animation settle
            return new[0]["address"]
        time.sleep(0.3)
    raise AssertionError("the window %s did not open" % title)


def close_test_windows():
    for c in clients():
        if c["class"] == TEST_WINDOW:
            hyprctl("dispatch 'hl.dsp.window.close({ window = \"address:%s\" })' > /dev/null" % c["address"])
    time.sleep(0.8)


def windows_lua(call):
    """A call into home/hypr/windows.lua, as the title bar and the rail make it."""
    return hyprctl("eval 'require(\"windows\").%s'" % call)


def drag(x, y, dx, dy):
    monitor = json.loads(hyprctl('monitors -j'))[0]
    w, h = (round(monitor[k] / monitor['scale']) for k in ('width', 'height'))
    args = ' '.join(str(int(n)) for n in (x, y, dx, dy, w, h))
    # Kitty runs +runpy in kitty.entry_points, not __main__. Call the helper explicitly.
    script = Path(__file__).with_name('drag.py').read_text() + '\ndrag(*map(int, sys.argv[1:]))'
    subprocess.run(['ssh', '-o', 'BatchMode=yes', 'nixos-vm',
                    SESSION + 'kitty +runpy ' + shlex.quote(script) + ' ' + args],
                   check=True, timeout=15)
    time.sleep(0.5)


def mark_spot(c, n):
    """The centre of a title bar's mark: 0 close, 1 maximise, 2 minimise (right to left)."""
    return int(c["at"][0] + c["size"][0] - 14 - 11 - n * 34), c["at"][1] - BAR // 2


def keys(text, mods=""):
    """Keys pressed on a virtual keyboard. Such a keyboard brings a keymap of its own, which the
    compositor's shortcuts read only when told to go by the symbol typed: so it is told, for the
    length of the press."""
    by_symbol = "hyprctl eval 'hl.config({ input = { resolve_binds_by_sym = %s } })' > /dev/null; "
    # The empty press after it lets the modifiers go: left held, every click after is a drag.
    vm(SESSION + by_symbol % "true" + "wlrctl keyboard type '%s'%s; wlrctl keyboard type ''; sleep 0.3; " % (text, " modifiers " + mods if mods else "") + by_symbol % "false")
    time.sleep(0.5)


class OnWatch(unittest.TestCase):
    """The header on this machine, the reasons under its condition, notices and open work."""

    def setUp(self):
        shell("local")
        self.assertFalse(self.read()["rehearsing"])

    def tearDown(self):
        s = self.read()
        if s["watch"]["open"]:
            shell("watchPanel")
        if s["notices"]["list"]:
            shell("noticeList")
        shell("deaf", "false")

    def read(self):
        return json.loads(shell("read"))

    def test_the_condition_agrees_with_what_the_machine_says(self):
        watch = self.read()["watch"]
        # Doors open to the network, counted here independently of the shell.
        listening = vm("ss -Hltun | awk '{print $1, $5}'").split("\n")
        doors = set()
        for line in filter(None, listening):
            proto, at = line.split()
            addr, port = at.rsplit(":", 1)
            if not re.match(r"^(127\.|\[::1\]|\[?fe80|.*%lo)", addr) and "%" not in addr:
                doors.add(proto + "/" + port)
        self.assertEqual(watch["doors"], len(doors), doors)
        failed = vm("systemctl --failed --no-legend --plain | wc -l").strip()
        self.assertEqual(len([r for r in watch["reasons"] if r.startswith("failed:")]), int(failed))
        self.assertIn(watch["condition"], ("calm", "watch", "alert"))

    def test_the_reasons_open_under_the_condition_and_escape_closes_them(self):
        a, _ = zone_x(zones(), "condition")
        pointer(a + 40, 23, click=True)
        time.sleep(0.6)
        self.assertTrue(self.read()["watch"]["open"])
        self.assertIn("namespace: artemis-watch,", layers())
        escape()
        time.sleep(0.4)
        self.assertFalse(self.read()["watch"]["open"])

    def test_a_silent_collector_is_said_and_forgotten_when_it_answers(self):
        # On an empty workspace it reads every two seconds; under windows every ten, and is patient for longer.
        home = workspace()
        try:
            workspace(SPARE)
            time.sleep(3)
            shell("deaf", "true")
            time.sleep(9)
            s = self.read()
            self.assertEqual(s["watch"]["condition"], "unknown")
            self.assertIsNone(s["watch"]["doors"])
            shell("deaf", "false")
            time.sleep(5)
            self.assertNotEqual(self.read()["watch"]["condition"], "unknown")
        finally:
            workspace(home)

    def test_the_handover_carries_the_same_reasons(self):
        watch = self.read()["watch"]
        text = shell("handover")
        self.assertIn(watch["line"], text)
        self.assertEqual(len(re.findall(r"(?m)^  \d+\. ", text)), len(watch["reasons"]))

    def test_notices_stand_are_answered_and_leave(self):
        self.assertTrue(self.read()["notices"]["serving"])
        before = self.read()["notices"]["kept"]
        vm(SESSION + "export DBUS_SESSION_BUS_ADDRESS=unix:path=$XDG_RUNTIME_DIR/bus; notify-send -t 4000 -a Check '<i>One</i>' 'two'; "
           "(notify-send -a Check -u critical -A yes=Yes Three > /tmp/artemis-answer 2>&1 &); sleep 1")
        n = self.read()["notices"]
        self.assertEqual(n["kept"], before + 2)
        last = max(n["standing"])
        x, y = (int(v) for v in shell("noticeSpot", "act:%d:yes" % last).split())
        left = int(re.search(r"xywh: (\d+) (\d+) \d+ \d+, a: [\d.]+, namespace: artemis-notices,", layers()).group(1))
        top = int(re.search(r"xywh: (\d+) (\d+) \d+ \d+, a: [\d.]+, namespace: artemis-notices,", layers()).group(2))
        pointer(left + x, top + y, click=True)
        time.sleep(0.6)
        self.assertEqual(vm("cat /tmp/artemis-answer").strip(), "yes")
        park()
        time.sleep(5)
        self.assertEqual([i for i in self.read()["notices"]["standing"] if i >= last - 1], [])

    def test_open_work_stands_on_the_glass_and_one_press_enters_it(self):
        quiet = spare_pair()
        other = quiet - 1
        hyprctl("dispatch 'hl.dsp.exec_cmd(\"kitty --class artemis-test-work --title Standing\", { workspace = \"%d silent\" })' > /dev/null; sleep 2.5" % other)
        try:
            hyprctl("dispatch 'hl.dsp.focus({ workspace = %d })' > /dev/null; sleep 1.5" % quiet)
            g = glass()
            self.assertEqual(g["mode"], "work")
            mine = next(c["address"] for c in json.loads(hyprctl("clients -j")) if c["class"] == "artemis-test-work")
            self.assertIn(mine, g["work"]["windows"])
            for _ in g["work"]["windows"]:
                if glass()["work"]["front"] == mine:
                    break
                shell("work", "next")
                time.sleep(0.5)
            self.assertEqual(glass()["work"]["title"], "Standing")
            shell("work", "enter")
            time.sleep(1)
            self.assertEqual(json.loads(hyprctl("activewindow -j"))["address"], mine)
        finally:
            vm("pkill -f '^[^ ]*kitty --class artemis-test-work'; sleep 1")


class Outside(unittest.TestCase):
    """What programs and pages say reaches the shell as words, and only as words."""

    def read(self):
        return json.loads(shell("read"))

    def tearDown(self):
        close_test_windows()

    def test_a_title_is_words_and_fetches_nothing(self):
        # A page names its own window. Read as markup, this one would be fetched by the shell.
        serve = ("import http.server,sys\n"
                 "class H(http.server.BaseHTTPRequestHandler):\n"
                 "    def do_GET(s): open('/tmp/artemis-fetched','a').write(s.path); s.send_response(404); s.end_headers()\n"
                 "    def log_message(s,*a): pass\n"
                 "h=http.server.HTTPServer(('127.0.0.1',18997),H); h.timeout=1\n"
                 "import time; end=time.time()+14\n"
                 "while time.time()<end: h.handle_request()\n")
        vm("rm -f /tmp/artemis-fetched; printf %%s %s > /tmp/artemis-serve.py" % shlex.quote(serve))
        subprocess.Popen(["ssh", "-o", "BatchMode=yes", "nixos-vm", "python3 /tmp/artemis-serve.py"])
        time.sleep(1.5)
        self.assertIn("404", vm("curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1:18997/control"))
        script = "/tmp/artemis-title.sh"
        title = '<img src="http://127.0.0.1:18997/seen-by-title.png">'
        vm("printf '%%s\\n' %s > %s" % (shlex.quote("exec kitty --class %s --title %s" % (TEST_WINDOW, shlex.quote(title))), script))
        home = workspace()
        try:
            hyprctl("dispatch 'hl.dsp.exec_cmd(\"sh %s\", { workspace = \"%d\" })' > /dev/null; sleep 2.5" % (script, SPARE))
            address = next(c["address"] for c in clients() if c["title"] == title)
            pointer(*rail_spot("window:" + address))  # its preview, with the title again
            time.sleep(2)
            park()
            windows_lua("glass()")                    # and its pane in the ring
            time.sleep(2)
        finally:
            workspace(home)
        self.assertEqual(vm("cat /tmp/artemis-fetched"), "/control")

    def test_a_program_cannot_blind_the_watch_with_its_name(self):
        home = workspace()
        # In one write: a shell's printf would send the first line on its own.
        code = "import time; open('/proc/self/comm', 'wb', 0).write(b'\\n@@ end\\n'); time.sleep(14)"
        child = subprocess.Popen(["ssh", "-o", "BatchMode=yes", "nixos-vm", "python3 -c " + shlex.quote(code)])
        try:
            workspace(SPARE)
            time.sleep(7)
            self.assertIn("(\n@@ end\n)", vm("cat /proc/[0-9]*/stat 2>/dev/null"))
            state = self.read()
            self.assertEqual(state["sys"]["status"], "LOCAL")
            self.assertNotEqual(state["level"], -1)
        finally:
            workspace(home)
            child.wait(20)

    def test_a_notice_that_changes_is_read_again(self):
        title = "Artemis check %d" % time.time()
        shell("glassDry", "true")  # only under test does the shell repeat a notice's words
        try:
            first = vm(SESSION + "notify-send -p -t 9000 '%s' 'forty percent'" % title).strip()
            time.sleep(0.5)
            vm(SESSION + "notify-send -r %s -t 9000 '%s' 'finished'" % (first, title))
            time.sleep(0.6)
            words = [n["body"] for n in self.read()["notices"]["words"] if n["title"] == title]
        finally:
            shell("glassDry", "false")
        self.assertEqual(words, ["finished"])
        self.assertEqual(self.read()["notices"]["words"], [])

    def test_the_administrator_at_the_keyboard_is_the_one_asked(self):
        # From inside the session: polkit asks the agent of the session that wants something.
        hyprctl("dispatch 'hl.dsp.exec_cmd(\"run0 --pipe --background= true\")' > /dev/null")
        try:
            for _ in range(20):
                state = self.read()["authority"]
                if state["asking"]:
                    break
                time.sleep(0.3)
            time.sleep(0.5)
            state = self.read()["authority"]
            self.assertTrue(state["asking"])
            self.assertGreater(state["accounts"], 1)
            self.assertEqual(state["account"], vm("id -un").strip())
            self.assertFalse(state["refused"])  # nothing was answered yet
        finally:
            escape()
            time.sleep(0.8)
        self.assertFalse(self.read()["authority"]["asking"])


class Settling(unittest.TestCase):
    """A home that is new, and an operator who asked for less movement."""

    def read(self):
        return json.loads(shell("read"))

    def test_an_application_added_to_the_home_is_found_and_forgotten_without_a_restart(self):
        entry = "~/.local/share/applications/artemis-test-entry.desktop"
        before = self.read()["start"]["applications"]
        vm("mkdir -p ~/.local/share/applications; printf '[Desktop Entry]\\nType=Application\\nName=Artemis Test Entry\\nExec=true\\n' > " + entry)
        try:
            time.sleep(2.5)
            self.assertEqual(self.read()["start"]["applications"], before + 1)
        finally:
            vm("rm -f " + entry)
        time.sleep(2.5)
        self.assertEqual(self.read()["start"]["applications"], before)

    def restart(self, setting=""):
        script = vm("ls ~/.config/hypr/start-shell.sh /etc/xdg/hypr/start-shell.sh 2>/dev/null | head -1").strip()
        hyprctl("dispatch 'hl.dsp.exec_cmd(\"env %s sh %s restart\")' > /dev/null; sleep 5" % (setting, script))

    def test_with_reduced_motion_the_desktop_holds_still(self):
        home = workspace()
        try:
            self.restart("ARTEMIS_REDUCED_MOTION=1")
            workspace(SPARE)
            time.sleep(2)
            first = self.read()["glass"]
            time.sleep(3)
            second = self.read()["glass"]
            self.assertTrue(second["live"])
            self.assertEqual(second["frames"], first["frames"])
            self.assertGreater(second["snapshots"], first["snapshots"])  # it still reads the machine
        finally:
            self.restart()
            workspace(home)


class Windows(unittest.TestCase):
    """Every window's frame, and what can be done to a window."""

    @classmethod
    def setUpClass(cls):
        cls.home = workspace()
        workspace(SPARE)
        shell("minute", CALM)

    @classmethod
    def tearDownClass(cls):
        close_test_windows()
        shell("play", 1)
        workspace(cls.home)
        park()

    def setUp(self):
        workspace(SPARE)
        pointer(30, 1300)

    def tearDown(self):
        close_test_windows()

    def test_new_windows_float_with_room_to_grab_each_title_bar(self):
        a = open_window("One")
        first = window(a)
        self.assertTrue(first["floating"])
        b = window(open_window("Two"))
        self.assertTrue(b["floating"])
        self.assertEqual(window(a)["at"], first["at"])
        self.assertEqual(window(a)["size"], first["size"])
        third = window(open_window('Three'))
        fourth = window(open_window('Four'))
        for c in (first, b, third, fourth):
            x, y = c["at"]
            w, h = c["size"]
            self.assertGreaterEqual(y - BAR, STRIP_H)
            self.assertGreater(x, 0)
            self.assertLess(x + w, layout_width())
            self.assertLess(y + h, rail()["box"][1])
        self.assertGreaterEqual(b["at"][1] - first["at"][1], BAR)
        self.assertAlmostEqual(first['at'][0], layout_width() - fourth['at'][0] - fourth['size'][0], delta=2)
        self.assertIn('bool: true', hyprctl('getoption general:snap:enabled'))
        self.assertIn('int: 0', hyprctl('getoption input:follow_mouse'))

    def test_a_window_that_insists_on_more_room_still_opens_on_the_screen(self):
        # Wireshark takes no less than about 1200 x 760, whatever frame it is offered.
        hyprctl("dispatch 'hl.dsp.exec_cmd(\"wireshark\", { workspace = \"%d silent\" })' > /dev/null" % SPARE)
        c = None
        for _ in range(24):
            c = next((c for c in clients() if c["class"] == "org.wireshark.Wireshark"), None)
            if c:
                break
            time.sleep(0.5)
        self.assertIsNotNone(c)
        self.addCleanup(hyprctl, "dispatch 'hl.dsp.window.close({ window = \"address:%s\" })' > /dev/null; sleep 1" % c["address"])
        time.sleep(2.5)
        c = window(c["address"])
        (x, y), (w, h) = c["at"], c["size"]
        self.assertGreater(w, 1020)  # it did insist
        self.assertGreaterEqual(x, 0)
        self.assertLessEqual(x + w, layout_width())
        self.assertGreaterEqual(y - BAR, STRIP_H - 14)
        self.assertLessEqual(y + h, rail()["box"][1])

    def test_a_new_frame_does_not_hide_the_survivor_when_the_first_closes(self):
        first = open_window('First')
        second = open_window('Second')
        windows_lua('close("address:%s")' % first)
        time.sleep(1)
        self.assertIsNone(window(first))
        third = open_window('Third')
        self.assertNotEqual(window(second)['at'], window(third)['at'])

    def test_every_window_wears_a_title_bar_with_its_title_and_three_marks(self):
        a = open_window("One")
        c = window(a)
        self.assertIn('int: %d' % BAR, hyprctl('getoption plugin:hyprbars:bar_height'))
        (x, y), (w, h) = c["at"], c["size"]
        self.assertIn("Hyprbar", hyprctl("decorations address:%s" % a))
        bar = Shot(x + w // 2 - 150, y - BAR + 4, 300, BAR - 8)  # its middle: the bar's own ground
        self.assertGreater(bar.count((0x0B, 0x12, 0x20), tol=10), 0.9 * bar.w * bar.h)  # the window's own ground
        title = Shot(x, y - BAR, 160, BAR)
        self.assertGreater(title.count((0xD6, 0xE0, 0xFC), tol=60), 40)   # "One", at the left
        for n, tone in enumerate((STEEL, STEEL, STEEL)):
            mx, my = mark_spot(c, n)
            self.assertGreater(Shot(mx - 12, my - 12, 24, 24).count(tone, tol=44), 12, n)
        mx, my = mark_spot(c, 3)  # and three only, however often the configuration was reloaded
        self.assertEqual(Shot(mx - 9, my - 9, 18, 18).count(MIST, tol=60), 0)
        self.assertEqual(vm("fc-list : family | grep -c 'Titillium Web'").strip() > "0", True)  # the bar's type is there to draw with

    def test_the_marks_minimise_maximise_and_close(self):
        a = open_window("One")
        open_window("Two")
        pointer(*mark_spot(window(a), 2), click=True)
        time.sleep(0.6)
        c = window(a)
        self.assertEqual(c["workspace"]["name"], HELD)
        self.assertEqual(c["tags"], ["minimized-from-%d" % SPARE])
        windows_lua('restore("address:%s")' % a)
        time.sleep(0.6)
        self.assertEqual(window(a)["workspace"]["id"], SPARE)
        self.assertEqual(window(a)["tags"], [])
        pointer(*mark_spot(window(a), 1), click=True)
        time.sleep(0.6)
        self.assertEqual(window(a)["fullscreen"], 1)  # maximised: the header and the rail stay
        pointer(*mark_spot(window(a), 1), click=True)
        time.sleep(0.6)
        self.assertEqual(window(a)["fullscreen"], 0)
        pointer(*mark_spot(window(a), 0), click=True)
        time.sleep(1.0)
        self.assertIsNone(window(a))

    def test_two_presses_on_the_bar_maximise_and_put_back(self):
        a = open_window("One")
        open_window("Two")
        for want in (1, 0):
            c = window(a)
            x, y = c["at"][0] + c["size"][0] // 2, c["at"][1] - BAR // 2
            vm(SESSION + "hyprctl dispatch 'hl.dsp.cursor.move({x=%d, y=%d})' > /dev/null; sleep 0.2; wlrctl pointer move 1 1; sleep 0.2; "
               "wlrctl pointer click left; sleep 0.08; wlrctl pointer click left; sleep 0.8" % (x, y))
            self.assertEqual(window(a)["fullscreen"], want)

    def test_the_keys_minimise_restore_maximise_and_reach_the_glass(self):
        a = open_window("One")
        c = window(a)
        pointer(c["at"][0] + 200, c["at"][1] + 200)  # the window in use
        keys("n", "SUPER")
        self.assertEqual(window(a)["workspace"]["name"], HELD)
        keys("n", "SUPER,SHIFT")
        self.assertEqual(window(a)["workspace"]["id"], SPARE)
        self.assertEqual(json.loads(hyprctl("activewindow -j")).get("address"), a)
        keys("f", "SUPER")
        self.assertEqual(window(a)["fullscreen"], 1)
        keys("f", "SUPER")
        self.assertEqual(window(a)["fullscreen"], 0)
        keys("g", "SUPER")  # to the Glass: a workspace with nothing on it
        there = json.loads(hyprctl("activeworkspace -j"))
        self.assertEqual(there["windows"], 0)
        self.assertNotEqual(there["id"], SPARE)
        keys("g", "SUPER")  # and back to the windows
        self.assertEqual(workspace(), SPARE)

    def test_a_minimised_window_comes_back_to_the_workspace_it_left(self):
        a = open_window("One")
        windows_lua('minimize("address:%s")' % a)
        time.sleep(0.5)
        elsewhere = workspace(SPARE - 1)
        self.assertEqual(elsewhere, SPARE - 1)
        self.assertEqual(window(a)["workspace"]["name"], HELD)
        windows_lua('restore("address:%s")' % a)
        time.sleep(0.8)
        self.assertEqual(workspace(), SPARE)  # it takes the operator with it
        self.assertEqual(window(a)["workspace"]["id"], SPARE)
        self.assertEqual(json.loads(hyprctl("activewindow -j")).get("address"), a)

    def test_a_request_to_minimise_from_elsewhere_is_served_the_same_way(self):
        # What an application's own minimise button sends, sent here by a tool.
        a = open_window("One")
        vm(SESSION + "wlrctl toplevel minimize title:One")
        time.sleep(0.8)
        c = window(a)
        self.assertEqual((c["workspace"]["name"], c["tags"]), (HELD, ["minimized-from-%d" % SPARE]))

    def test_what_is_minimised_survives_a_reload_of_the_configuration(self):
        a = open_window("One")
        windows_lua('minimize("address:%s")' % a)
        hyprctl("reload config-only > /dev/null; sleep 2")
        self.assertEqual(hyprctl("configerrors").strip(), "")
        c = window(a)
        self.assertEqual((c["workspace"]["name"], c["tags"]), (HELD, ["minimized-from-%d" % SPARE]))
        windows_lua('restore("address:%s")' % a)
        time.sleep(0.6)
        self.assertEqual(window(a)["workspace"]["id"], SPARE)

    def test_a_program_without_a_header_of_its_own_is_given_one(self):
        # nwg-look is GTK and leaves its frame to the compositor.
        before = {c["address"] for c in clients()}
        hyprctl("dispatch 'hl.dsp.exec_cmd(\"nwg-look\", { workspace = \"%d silent\" })' > /dev/null; sleep 4" % SPARE)
        new = [c for c in clients() if c["address"] not in before]
        self.assertEqual([c["class"] for c in new], ["nwg-look"])
        try:
            hyprctl("dispatch 'hl.dsp.focus({ window = \"address:%s\" })' > /dev/null; sleep 0.5" % new[0]["address"])
            for n in range(3):
                x, y = mark_spot(window(new[0]["address"]), n)
                self.assertGreater(Shot(x - 11, y - 11, 22, 22).count(STEEL, tol=40), 12, n)
        finally:
            hyprctl("dispatch 'hl.dsp.window.close({ window = \"address:%s\" })' > /dev/null; sleep 0.6" % new[0]["address"])

    def test_an_edge_is_dragged_to_resize(self):
        self.assertIn("bool: true", hyprctl("getoption general:resize_on_border"))
        a = open_window('Resize')
        before = window(a)
        (x, y), (w, h) = before['at'], before['size']
        drag(x + w + 2, y + h + 2, -96, -72)
        after = window(a)
        self.assertEqual(after['at'], [x, y])
        self.assertLess(after['size'][0], w - 55)
        self.assertLess(after['size'][1], h - 40)

    def test_a_title_bar_drag_moves_without_resizing(self):
        a = open_window('Move')
        before = window(a)
        x, y = before['at']
        drag(x + 180, y - BAR // 2, 88, 64)
        after = window(a)
        self.assertGreater(after['at'][0], x + 50)
        self.assertGreater(after['at'][1], y + 35)
        self.assertEqual(after['size'], before['size'])


def rail():
    return json.loads(shell("read"))["rail"]


def rail_spot(key):
    """Where something on the rail is on screen: glass, workspace:<id>, window:<address>, preview:<action>."""
    return tuple(int(n) for n in shell("railSpot", key).split())


class Rail(unittest.TestCase):
    """The rail at the bottom of the screen: every window by the workspace it is on."""

    @classmethod
    def setUpClass(cls):
        cls.home = workspace()
        workspace(SPARE)
        shell("minute", CALM)

    @classmethod
    def tearDownClass(cls):
        close_test_windows()
        shell("play", 1)
        workspace(cls.home)
        park()

    def setUp(self):
        workspace(SPARE)
        pointer(30, 1300)

    def tearDown(self):
        pointer(30, 1300)
        close_test_windows()

    def test_it_stands_at_the_bottom_and_windows_stop_above_it(self):
        m = json.loads(hyprctl("monitors -j"))[0]
        sw, sh_ = round(m["width"] / m["scale"]), round(m["height"] / m["scale"])
        self.assertRegex(layers().split("Layer level 3")[0], r"namespace: artemis-rail,")
        x, y, w, h = rail()["box"]
        self.assertLess(abs(x + w / 2 - sw / 2), 3)       # centred
        self.assertLessEqual(y + h, sh_)
        self.assertGreater(y, sh_ - 70)
        self.assertLessEqual(x + w, sw - 296)              # clear of the command card's corner
        c = window(open_window("One"))
        self.assertLess(c["at"][1] + c["size"][1], y - 8)  # a new window ends above it

    def test_it_lists_every_window_on_the_workspace_it_is_on(self):
        a, b = open_window("One"), open_window("Two")
        r = rail()
        want = {}
        for c in clients():
            if c["workspace"].get("id", -1) > 0:
                want.setdefault(c["workspace"]["id"], set()).add(c["address"])
        want.setdefault(SPARE, set())
        self.assertEqual({g["id"]: set(g["windows"]) for g in r["groups"]}, want)
        self.assertEqual([g["id"] for g in r["groups"] if g["here"]], [SPARE])
        self.assertEqual(set(r["groups"][[g["id"] for g in r["groups"]].index(SPARE)]["windows"]), {a, b})
        self.assertFalse(r["glass"])
        bx, by, bw, bh = r["box"]
        for address in (a, b):  # each has its place on the rail
            x, y = rail_spot("window:" + address)
            self.assertTrue(bx < x < bx + bw and by < y < by + bh, (x, y))

    def test_a_press_brings_a_window_forward_minimises_it_and_brings_it_back(self):
        # The rail also holds the operator's minimised windows across workspaces.
        held_before = rail()["held"]
        a, b = open_window("One"), open_window("Two")
        active = lambda: json.loads(hyprctl("activewindow -j")).get("address")
        c = window(b)
        pointer(c["at"][0] + 100, c["at"][1] + 100, click=True)
        self.assertEqual(active(), b)
        pointer(*rail_spot("window:" + a), click=True)   # another window: it comes forward
        time.sleep(0.7)
        self.assertEqual(active(), a)
        pointer(*rail_spot("window:" + a), click=True)   # the window in use: it is minimised
        time.sleep(0.8)
        self.assertEqual(window(a)["workspace"]["name"], HELD)
        r = rail()
        self.assertCountEqual(r["held"], held_before + [a])
        self.assertNotIn(a, [w for g in r["groups"] for w in g["windows"]])
        pointer(30, 1300)
        pointer(*rail_spot("window:" + a), click=True)   # a held window: it comes back, in use
        time.sleep(0.8)
        self.assertEqual(window(a)["workspace"]["id"], SPARE)
        self.assertEqual(active(), a)
        self.assertCountEqual(rail()["held"], held_before)

    def test_a_busy_compositor_does_not_leave_the_list_of_windows_behind(self):
        # A recording or a title that never rests sends events without a pause between them.
        noisy = "sh -c 'n=0; while :; do n=$((n+1)); printf \"\\\\033]2;busy %s\\\\007\" $n; sleep 0.01; done'"
        script = "/tmp/artemis-noisy.sh"
        vm("printf '%%s\\n' %s > %s" % (shlex.quote("exec kitty --class %s %s" % (TEST_WINDOW, noisy)), script))
        hyprctl("dispatch 'hl.dsp.exec_cmd(\"sh %s\", { workspace = \"%d silent\" })' > /dev/null; sleep 2.5" % (script, SPARE - 1))
        try:
            self.assertTrue(any(c["title"].startswith("busy") for c in clients()))
            a = open_window("Late")
            time.sleep(1)
            self.assertIn(a, [w for g in rail()["groups"] for w in g["windows"]])
        finally:
            close_test_windows()
            vm("rm -f " + script)

    def test_the_keyboard_returns_to_the_window_in_use_when_a_panel_closes(self):
        a, b = open_window("Used"), open_window("Beside")
        c, d = window(a), window(b)
        windows_lua('enter("address:%s")' % a)
        # Over the other window, where the one in use does not reach.
        x, y = d["at"][0] + d["size"][0] - 40, d["at"][1] + 200
        self.assertGreater(x, c["at"][0] + c["size"][0] + 20)
        pointer(x, y)
        active = lambda: json.loads(hyprctl("activewindow -j")).get("address")
        self.assertEqual(active(), a)
        for panel in ("watchPanel", "start", "apps"):
            at = hyprctl("cursorpos").strip()
            shell(panel)
            time.sleep(0.6)
            escape()
            time.sleep(1)
            state = json.loads(shell("read"))
            self.assertFalse(state["watch"]["open"] or state["startOpen"], panel)
            self.assertEqual((active(), hyprctl("cursorpos").strip()), (a, at), panel)

    def test_a_window_brought_forward_is_not_left_under_another(self):
        a, b = open_window("Under", painted=True), open_window("Over")
        c, d = window(a), window(b)
        # Inside both, below the text and clear of both edges.
        x = d["at"][0] + 260
        y = min(c["at"][1] + c["size"][1], d["at"][1] + d["size"][1]) - 60
        self.assertLess(x + 40, c["at"][0] + c["size"][0])
        # The first one's ground as this GPU draws it, from the strip the second leaves free.
        paint = tuple(Shot(c["at"][0] + 40, y, 20, 20).px[:3])
        seen = lambda: Shot(x, y, 20, 20).count(paint, tol=12) > 200
        self.assertFalse(seen(), "the second window opens over the first")
        for call in ("enter", "press"):
            windows_lua('%s("address:%s")' % (call, a))
            time.sleep(0.6)
            self.assertTrue(seen(), call)
            windows_lua('enter("address:%s")' % b)
            time.sleep(0.6)
            self.assertFalse(seen(), call)
        windows_lua('minimize("address:%s")' % a)
        windows_lua('restore("address:%s")' % a)
        time.sleep(0.8)
        self.assertTrue(seen(), "restore")

    def test_a_window_on_another_workspace_is_a_press_away(self):
        a = open_window("One")
        workspace(SPARE - 1)
        self.assertEqual([g["id"] for g in rail()["groups"] if g["here"]], [SPARE - 1])
        pointer(*rail_spot("window:" + a), click=True)
        time.sleep(0.8)
        self.assertEqual(workspace(), SPARE)
        self.assertEqual(json.loads(hyprctl("activewindow -j")).get("address"), a)
        workspace(SPARE - 1)
        pointer(30, 1300)
        pointer(*rail_spot("workspace:%d" % SPARE), click=True)  # or by its workspace's number
        time.sleep(0.8)
        self.assertEqual(workspace(), SPARE)

    def test_the_key_to_the_glass_parts_from_the_windows_and_returns(self):
        open_window("One")
        self.assertFalse(rail()["glass"])
        pointer(*rail_spot("glass"), click=True)
        time.sleep(0.9)
        there = json.loads(hyprctl("activeworkspace -j"))
        self.assertEqual(there["windows"], 0)
        self.assertTrue(rail()["glass"])
        self.assertTrue(glass()["live"])
        pointer(30, 1300)
        pointer(*rail_spot("glass"), click=True)
        time.sleep(0.9)
        self.assertEqual(workspace(), SPARE)

    def test_pointing_at_a_window_shows_it_live_with_its_controls(self):
        a = open_window("One", painted=True)
        b = open_window("Two")
        ground = lambda c: Shot(c["at"][0] + 60, c["at"][1] + 200, 20, 20).commonest()
        paint = ground(window(a))  # as the terminal draws it, which is not the colour as written
        self.assertGreater(sum(abs(p - q) for p, q in zip(paint, ground(window(b)))), 30)
        pointer(*rail_spot("window:" + a))
        time.sleep(1.6)
        r = rail()
        self.assertEqual(r["preview"], a)
        self.assertRegex(layers(), r"namespace: artemis-rail-preview,")
        px, py, pw, ph = r["picture"]
        self.assertLess(py + ph, r["box"][1])  # above the rail
        picture = Shot(px, py, pw, ph)
        self.assertGreater(picture.count(paint, tol=14), 0.8 * picture.w * picture.h)  # that very window, as it is now
        pointer(*rail_spot("preview:minimize"), click=True)
        time.sleep(0.8)
        self.assertEqual(window(a)["workspace"]["name"], HELD)
        pointer(30, 1300)
        time.sleep(0.8)
        self.assertEqual(rail()["preview"], "")              # it folds when the pointer leaves
        self.assertNotRegex(layers(), r"namespace: artemis-rail-preview,")
        pointer(*rail_spot("window:" + a))                   # a held window can be seen too
        time.sleep(1.4)
        self.assertEqual(rail()["preview"], a)
        pointer(*rail_spot("preview:close"), click=True)
        time.sleep(1.0)
        self.assertIsNone(window(a))

    def test_the_window_in_use_is_lit(self):
        a, b = open_window("One"), open_window("Two")
        c = window(b)
        pointer(c["at"][0] + 100, c["at"][1] + 100, click=True)
        time.sleep(0.5)
        lit = {}
        for address in (a, b):
            x, y = rail_spot("window:" + address)
            lit[address] = Shot(x - 60, y - 22, 120, 44).count(NEON, tol=6)
        self.assertGreater(lit[b], 40)
        self.assertGreater(lit[b], 3 * lit[a] + 20)

    def test_the_glass_leaves_it_room(self):
        self.assertLessEqual(glass()["bezel"][3], rail()["box"][1])


if __name__ == "__main__":
    unittest.main()
