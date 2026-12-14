"""Exercise target cleanup and offline installer contracts without touching disks."""
import importlib.util
from pathlib import Path
import sys
import tempfile
import types
import unittest

sys.dont_write_bytecode = True

ROOT = Path(__file__).resolve().parents[1]
INCLUDES = ROOT / 'config/includes.chroot'
MODULES = INCLUDES / 'usr/lib/calamares/modules'


def load_job(name, target):
    fake = types.SimpleNamespace(globalstorage=types.SimpleNamespace(value=lambda key: str(target)))
    sys.modules['libcalamares'] = fake
    spec = importlib.util.spec_from_file_location(name, MODULES / name / 'main.py')
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


class InstallerTests(unittest.TestCase):
    def test_jobs_refuse_live_root(self):
        for name in ('lightdistro-prepare', 'lightdistro-finish'):
            self.assertIsNotNone(load_job(name, '/').run())
            self.assertIsNotNone(load_job(name, 'relative/path').run())

    def test_cleanup_removes_launchers_and_preserves_user_data(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            files = {
                'etc/apt/sources.list': 'deb file:/run/live/medium trixie main',
                'etc/apt/sources.list.d/debian.sources': 'duplicate',
                'home/alex/Desktop/install-lightdistro.desktop': 'installer',
                'home/alex/Desktop/notes.txt': 'keep my work',
                'etc/sudoers.d/live': 'temporary rule',
                'etc/sudoers.d/admin': 'preserve admin settings',
            }
            for name, content in files.items():
                path = root / name
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_text(content)
            self.assertIsNone(load_job('lightdistro-finish', root).run())
            self.assertFalse((root / 'home/alex/Desktop/install-lightdistro.desktop').exists())
            self.assertEqual((root / 'home/alex/Desktop/notes.txt').read_text(), 'keep my work')
            self.assertTrue((root / 'etc/sudoers.d/admin').exists())
            self.assertFalse((root / 'etc/sudoers.d/live').exists())
            sources = (root / 'etc/apt/sources.list').read_text()
            self.assertIn('trixie-security', sources)
            self.assertIn('non-free-firmware', sources)
            self.assertNotIn('file:', sources)
            self.assertEqual(list((root / 'etc/apt/sources.list.d').iterdir()), [])

    def test_prepare_keeps_existing_grub_options(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            (root / 'etc/default').mkdir(parents=True)
            (root / 'etc/initramfs-tools/conf.d').mkdir(parents=True)
            grub = root / 'etc/default/grub'
            grub.write_text('GRUB_ENABLE_CRYPTODISK=y\n')
            self.assertIsNone(load_job('lightdistro-prepare', root).run())
            self.assertIn('GRUB_ENABLE_CRYPTODISK=y', grub.read_text())
            self.assertIn('GRUB_DISTRIBUTOR="LightDistro"', grub.read_text())
            self.assertEqual((root / 'etc/initramfs-tools/conf.d/lightdistro-permissions').read_text(), 'UMASK=0077\n')

    def test_installation_flow_is_offline(self):
        settings = (INCLUDES / 'etc/calamares/settings.conf').read_text()
        self.assertNotIn('sources-media', settings)
        self.assertNotIn('bootloader-config', settings)
        self.assertLess(settings.index('- lightdistro-prepare'), settings.index('- bootloader\n'))
        self.assertLess(settings.index('- lightdistro-finish'), settings.index('- umount'))
        self.assertIn('prompt-install: true', settings)
        package_jobs = (INCLUDES / 'etc/calamares/modules/packages.conf').read_text()
        self.assertIn('update_db: false', package_jobs)
        self.assertNotIn('install:', package_jobs)
        packages = (ROOT / 'config/package-lists/desktop.list.chroot').read_text().splitlines()
        for package in ('grub-pc-bin', 'grub-efi-amd64-bin', 'grub2-common', 'cryptsetup-initramfs', 'mate-polkit'):
            self.assertIn(package, packages)


if __name__ == '__main__':
    unittest.main()
