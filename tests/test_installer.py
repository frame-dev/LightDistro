"""Exercise target cleanup and offline installer contracts without touching disks."""
import importlib.util
import json
from configparser import ConfigParser
from pathlib import Path
import sys
import tempfile
import types
import unittest
from xml.etree import ElementTree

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
            guest_source = 'etc/apt/sources.list.d/lightdistro-virtualbox.sources'
<<<<<<< HEAD
            editor_source = 'etc/apt/sources.list.d/lightdistro-vscodium.sources'
=======
>>>>>>> a691b805772ff452dffef4b62eca037d982ded6b
            files = {
                'etc/apt/sources.list': 'deb file:/run/live/medium trixie main',
                'etc/apt/sources.list.d/debian.sources': 'duplicate',
                guest_source: (INCLUDES / guest_source).read_text(),
<<<<<<< HEAD
                editor_source: (INCLUDES / editor_source).read_text(),
=======
>>>>>>> a691b805772ff452dffef4b62eca037d982ded6b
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
<<<<<<< HEAD
            self.assertEqual(set((root / 'etc/apt/sources.list.d').iterdir()),
                             {root / guest_source, root / editor_source})
            for path in (guest_source, editor_source):
                self.assertEqual((root / path).read_text(), files[path])
=======
            self.assertEqual(list((root / 'etc/apt/sources.list.d').iterdir()), [root / guest_source])
            self.assertEqual((root / guest_source).read_text(), files[guest_source])
>>>>>>> a691b805772ff452dffef4b62eca037d982ded6b

    def test_shell_and_desktop_defaults(self):
        packages = (ROOT / 'config/package-lists/common.list.chroot').read_text().splitlines()
        packages += (ROOT / 'config/package-lists/desktop.list.chroot').read_text().splitlines()
        cleanup = (INCLUDES / 'etc/calamares/modules/packages.conf').read_text()
        for package in ('zsh', 'htop', 'fastfetch', 'openjdk-25-jdk', 'maven', 'git',
                        'open-vm-tools', 'open-vm-tools-desktop', 'fasttrack-archive-keyring'):
            self.assertIn(package, packages)
            self.assertNotIn(f'- {package}\n', cleanup)
        users = (INCLUDES / 'etc/calamares/modules/users.conf').read_text()
        self.assertRegex(users, r'(?m)^user:\n +shell: /usr/bin/zsh$')
        hook = (ROOT / 'config/hooks/live/0090-lightdistro-base.hook.chroot').read_text()
        self.assertIn('DSHELL=/usr/bin/zsh', hook)
        self.assertIn('useradd -D -s /usr/bin/zsh', hook)
        self.assertTrue((INCLUDES / 'etc/skel/.zshrc').is_file())

    def test_wsl_first_launch(self):
        config = ConfigParser()
        config.read(ROOT / 'wsl/wsl-distribution.conf')
        oobe = config['oobe']
        self.assertEqual(oobe['defaultName'], 'LightDistro')
        self.assertEqual(oobe.getint('defaultUid'), 1000)
        command = Path(oobe['command']).name
        setup = (ROOT / 'wsl' / command).read_text()
        self.assertIn('--uid ' + oobe['defaultUid'], setup)
        self.assertIn('--shell /usr/bin/zsh', setup)
        self.assertIn('--groups sudo', setup)
        self.assertIn('passwd "$username"', setup)
        dockerfile = (ROOT / 'builder/Dockerfile.wsl').read_text()
        self.assertIn(f'COPY wsl/{command} /usr/local/sbin/', dockerfile)
        self.assertIn('--exclude=etc/resolv.conf', dockerfile)
        self.assertIn('config/package-lists/common.list.chroot', dockerfile)
        packages = (ROOT / 'config/package-lists/common.list.chroot').read_text().splitlines()
        for package in ('zsh', 'sudo', 'htop', 'fastfetch', 'openjdk-25-jdk', 'maven', 'git'):
            self.assertIn(package, packages)
        self.assertIn('usr/bin/fastfetch', dockerfile)
        for package in ('lightdm', 'calamares', 'open-vm-tools', 'live-boot', 'bluez', 'firmware-iwlwifi'):
            self.assertNotIn(package, packages)

    def test_shared_zsh_setup(self):
        rc = (INCLUDES / 'etc/skel/.zshrc').read_text()
        load = rc.index('source "$ZSH/oh-my-zsh.sh"')
        self.assertIn('ZSH_THEME="simple"', rc[:load])
        self.assertIn('plugins=(zsh-autosuggestions)', rc[:load])
        self.assertNotIn('PROMPT=', rc[load:])
        self.assertNotIn('git clone', rc)
        hook = (ROOT / 'config/hooks/live/0090-lightdistro-base.hook.chroot').read_text()
        for repo in ('ohmyzsh/ohmyzsh', 'zsh-users/zsh-autosuggestions'):
            self.assertIn(f'https://github.com/{repo}.git', hook)
        for check in ('scripts/check-iso.sh', 'builder/Dockerfile.wsl'):
            files = (ROOT / check).read_text()
            for required in ('oh-my-zsh.sh', 'themes/simple.zsh-theme',
                             'zsh-autosuggestions/zsh-autosuggestions.zsh',
                             'PowerlineSymbols.otf', 'Hack-Regular.ttf'):
                self.assertIn(required, files)

    def test_terminal_fonts(self):
        packages = (ROOT / 'config/package-lists/common.list.chroot').read_text().splitlines()
        for package in ('fonts-hack', 'fonts-powerline', 'fontconfig'):
            self.assertIn(package, packages)
        path = INCLUDES / 'etc/skel/.config/xfce4/xfconf/xfce-perchannel-xml/xfce4-terminal.xml'
        terminal = ElementTree.parse(path)
        self.assertEqual(terminal.find("property[@name='font-use-system']").get('value'), 'false')
        config = ConfigParser()
        config.read(ROOT / 'wsl/wsl-distribution.conf')
        template = Path(config['windowsterminal']['profileTemplate']).name
        face = json.loads((ROOT / 'wsl' / template).read_text())['profiles'][0]['font']['face']
        self.assertEqual(face, 'Hack')
        self.assertEqual(terminal.find("property[@name='font-name']").get('value'), f'{face} 11')

    def test_guest_integrations(self):
        apt = INCLUDES / 'etc/apt'
        source = (apt / 'sources.list.d/lightdistro-virtualbox.sources').read_text()
        self.assertIn('Suites: trixie-fasttrack', source)
        self.assertIn('Signed-By: /usr/share/keyrings/fasttrack-archive-keyring.gpg', source)
        pins = (apt / 'preferences.d/lightdistro-virtualbox').read_text()
        self.assertIn('Package: virtualbox-guest-utils virtualbox-guest-x11', pins)
        self.assertIn('Package: *\nPin: origin fasttrack.debian.net\nPin-Priority: -1', pins)
        for service, platform in [('open-vm-tools', 'vmware'), ('virtualbox-guest-utils', 'oracle')]:
            override = INCLUDES / f'etc/systemd/system/{service}.service.d/lightdistro.conf'
            self.assertIn(f'ConditionVirtualization={platform}', override.read_text())
        kernel = (ROOT / 'scripts/build-kernel.sh').read_text()
        for driver in ('VMWARE_PVSCSI', 'VMXNET3', 'DRM_VMWGFX', 'VBOXGUEST', 'VBOXSF_FS', 'DRM_VBOXVIDEO'):
            self.assertIn(driver, kernel.split())

    def test_vm_disk_drivers_are_built_in(self):
        kernel = (ROOT / 'scripts/build-kernel.sh').read_text()
        storage = kernel.split('vm_storage=(', 1)[1].split(')', 1)[0].split()
        modules = kernel.split('for flag in "${guest_drivers[@]}"', 1)[1].split('; do', 1)[0].split()
        verify = (ROOT / 'scripts/check-iso.sh').read_text()
        self.assertIn('for flag in "${vm_storage[@]}"; do scripts/config --enable', kernel)
        for driver in ('BLK_DEV_SD', 'FUSION', 'FUSION_SPI', 'FUSION_SAS',
                       'VMWARE_PVSCSI', 'SATA_AHCI', 'BLK_DEV_NVME'):
            self.assertIn(driver, storage)
            self.assertNotIn(driver, modules)
            self.assertIn(driver, verify.replace(';', ' ').split())
        self.assertIn('cmp kernel.config /tmp/installed.config', verify)
        self.assertIn('cmp - /tmp/live-kernel', verify)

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
