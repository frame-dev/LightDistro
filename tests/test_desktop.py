"""Check offline desktop assets and exercise Xfce actions without a display."""
from configparser import ConfigParser
from pathlib import Path
import runpy
import subprocess
import unittest
from unittest.mock import patch
from xml.etree import ElementTree

ROOT = Path(__file__).resolve().parents[1]
IMAGE = ROOT / 'config/includes.chroot'
APPS = IMAGE / 'usr/local/bin'
SETTINGS = IMAGE / 'etc/skel/.config/xfce4/xfconf/xfce-perchannel-xml'
APPEARANCE = runpy.run_path(str(APPS / 'lightdistro-appearance'))
HARDWARE = runpy.run_path(str(APPS / 'lightdistro-hardware'))


class DesktopTests(unittest.TestCase):
    def test_wireless_support(self):
        packages = (ROOT / 'config/package-lists/desktop.list.chroot').read_text().splitlines()
        for package in ('network-manager', 'wpasupplicant', 'wireless-regdb', 'bluez',
                        'blueman', 'wireplumber', 'libspa-0.2-bluetooth', 'iw', 'rfkill',
                        'firmware-iwlwifi', 'firmware-mediatek', 'firmware-brcm80211',
                        'firmware-realtek', 'firmware-atheros'):
            self.assertIn(package, packages)
        hook = (ROOT / 'config/hooks/live/0100-lightdistro.hook.chroot').read_text()
        self.assertIn('systemctl enable NetworkManager bluetooth.service', hook)
        kernel = (ROOT / 'scripts/build-kernel.sh').read_text()
        verifier = (ROOT / 'scripts/check-iso.sh').read_text()
        flags, checks = kernel.split('make olddefconfig')
        self.assertIn('scripts/config --keep-case --module "$flag"', flags)
        for driver in ('IWLWIFI', 'ATH11K_PCI', 'BRCMFMAC_PCIE', 'RTW89_8852BE',
                       'MT76x2E', 'MT7921U', 'BT_HCIBTUSB', 'BT_HCIBTUSB_MTK',
                       'BT_HCIBTUSB_RTL', 'BT_HCIBTUSB_BCM', 'UHID', 'USB_RTL8152'):
            for source in (flags, checks, verifier):
                self.assertIn(driver, source.split())

    def test_hardware_report_continues_after_failure(self):
        results = [FileNotFoundError('missing tool'), subprocess.TimeoutExpired('sample', 6),
                   subprocess.CompletedProcess([], 0, 'sda  disk  32G', '')]
        with patch('subprocess.run', side_effect=results) as run:
            result = HARDWARE['report']([('Check', ['sample'])] * 3)
        self.assertIn('missing tool', result)
        self.assertIn('timed out', result)
        self.assertIn('sda  disk', result)
        self.assertTrue(all(call.kwargs['timeout'] for call in run.call_args_list))

    def test_login_and_desktop_assets(self):
        greeter = ConfigParser(interpolation=None)
        greeter.read(IMAGE / 'etc/lightdm/lightdm-gtk-greeter.conf')
        login = greeter['greeter']
        self.assertFalse(login.getboolean('user-background'))
        self.assertEqual(login['background'], '/usr/share/backgrounds/lightdistro/alpine-moon.svg')
        settings = ElementTree.parse(SETTINGS / 'xsettings.xml')
        for name, key in [('ThemeName', 'theme-name'), ('IconThemeName', 'icon-theme-name')]:
            self.assertEqual(settings.find(f".//property[@name='{name}']").get('value'), login[key])
        self.assertEqual(APPEARANCE['STYLES']['Dark'], (login['theme-name'], login['icon-theme-name']))
        for image in APPEARANCE['ARTWORK'].values():
            svg = ElementTree.parse(IMAGE / 'usr/share/backgrounds/lightdistro' / image)
            self.assertEqual(svg.getroot().get('viewBox'), '0 0 1920 1080')
            ids = {element.get('id') for element in svg.iter()}
            for use in svg.iter('{http://www.w3.org/2000/svg}use'):
                self.assertIn(use.get('{http://www.w3.org/1999/xlink}href')[1:], ids)
        for name in ('lightdistro-appearance', 'lightdistro-hardware'):
            launcher = ConfigParser()
            launcher.read(IMAGE / f'usr/share/applications/{name}.desktop')
            self.assertEqual(launcher['Desktop Entry']['Exec'], f'/usr/local/bin/{name}')

    def test_styles_change_windows_and_icons_only(self):
        for name, (theme, icons) in APPEARANCE['STYLES'].items():
            with patch('subprocess.run') as run:
                APPEARANCE['apply_style'](name)
            changes = {args[0][4]: args[0][-1] for args, _ in run.call_args_list}
            self.assertEqual(changes, {'/Net/ThemeName': theme, '/Net/IconThemeName': icons,
                                       '/general/theme': theme})

    def test_preserve_existing_background_and_set_new_display(self):
        displays = 'Monitors: 2\n 0: +*eDP-1 1920/300x1080/168+0+0 eDP-1\n 1: +Virtual-1 800/200x600/150+1920+0 Virtual-1\n'
        with patch('subprocess.check_output', return_value=displays), patch('subprocess.run') as run:
            run.side_effect = [subprocess.CompletedProcess([], 0), subprocess.CompletedProcess([], 1), None]
            APPEARANCE['apply_background']('Alpine Moon', initialize=True)
            writes = [args[0] for args, _ in run.call_args_list if '-s' in args[0]]
            self.assertEqual(len(writes), 1)
            self.assertIn('/backdrop/screen0/monitorVirtual-1/workspace0/last-image', writes[0])
            self.assertTrue(writes[0][-1].endswith('alpine-moon.svg'))
            run.reset_mock(side_effect=True)
            APPEARANCE['apply_background']('Polar Silk')
            self.assertEqual(run.call_count, 2)
            for args, _ in run.call_args_list:
                self.assertTrue(args[0][-1].endswith('polar-silk.svg'))
