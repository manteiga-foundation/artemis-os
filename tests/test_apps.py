"""Offline consistency checks. These do not prove a package runs on the guest."""
import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


class DesktopApps(unittest.TestCase):
    def test_lock_provider_is_configured(self):
        self.assertIn('programs.hyprlock.enable = true;', (ROOT / 'nixos/desktop.nix').read_text())

    def test_desktop_dependencies_outside_gnome(self):
        source = (ROOT / 'nixos/desktop.nix').read_text()
        self.assertIn('services.gnome.evolution-data-server.enable = true;', source)
        lua = (ROOT / 'home/hypr/hyprland.lua').read_text()
        for command in ('playerctl', 'brightnessctl'):
            self.assertIn('exec_cmd("' + command + ' ', lua)
            self.assertIn(command, re.sub(r'#.*', '', source).split())

    def test_local_workbench_is_part_of_the_desktop(self):
        source = (ROOT / 'nixos/desktop.nix').read_text()
        packages = re.sub(r'#.*', '', source).split()
        for name in ('firefox', 'thunderbird', 'gnome-calendar', 'element-desktop',
                     'libreoffice', 'joplin-desktop', 'papers', 'keepassxc', 'vscodium',
                     'podman', 'qemu', 'gitg', 'networkmanagerapplet', 'pavucontrol',
                     'btop', 'seahorse', 'gnome-logs', 'gnome-calculator'):
            self.assertIn(name, packages)
        self.assertNotIn('permittedInsecurePackages', source)

    def test_files_and_terminal_have_distinct_declared_launchers(self):
        lua = (ROOT / 'home/hypr/hyprland.lua').read_text()
        programs = dict(re.findall(r'^local (\w+)\s*=\s*"([^"]+)"', lua, re.M))
        self.assertNotEqual(programs['fileManager'], programs['terminal'])
        packages = (ROOT / 'nixos/desktop.nix').read_text().split('environment.systemPackages = with pkgs; [')[1].split('];')[0]
        names = re.sub(r'#.*', '', packages).split()
        for key, variable, program in [('E', 'fileManager', 'nautilus'), ('Q', 'terminal', 'kitty')]:
            self.assertEqual(programs[variable], program)
            self.assertIn(program, names)
            self.assertIn(f'hl.bind(mainMod .. " + {key}", hl.dsp.exec_cmd({variable}))', lua)
        self.assertIn('gnome-text-editor', names)
