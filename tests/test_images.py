"""Regression checks for outdated ISO and WSL outputs."""
import hashlib
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
DOCKERFILE = (ROOT / 'builder/Dockerfile.wsl').read_text().replace('\\\n', ' ')
INPUTS = DOCKERFILE.split('sha256sum ')[-1].split('>>')[0].split()


class ImageTests(unittest.TestCase):
    @unittest.skipUnless(shutil.which('zsh'), 'Zsh is required for the history check')
    def test_build_probe_seeds_searchable_zsh_history(self):
        hook = (ROOT / 'config/hooks/live/0090-lightdistro-base.hook.chroot').read_text()
        # Exercise the same -c history lookup as the build, without needing
        # a terminal, a user's startup files or a network clone of the plugin.
        start = hook.index('    builtin print -s')
        end = hook.index('    _zsh_autosuggest_strategy_history', start)
        probe = 'fail() { print -ru2 -- "$*"; exit 1; }\n' + hook[start:end]
        with tempfile.TemporaryDirectory() as tmp:
            result = subprocess.run(['zsh', '-flic', probe], cwd=tmp, capture_output=True,
                                    env=dict(os.environ, ZDOTDIR=tmp, HOME=tmp), text=True)
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_debian_base_is_configurable_in_every_stage(self):
<<<<<<< HEAD
        for filename in ('Dockerfile.wsl', 'Dockerfile.kernel', 'Dockerfile', 'Dockerfile.arm64'):
            lines = (ROOT / 'builder' / filename).read_text().splitlines()
            self.assertEqual(lines[0], 'ARG DEBIAN_IMAGE=debian:trixie')
            bases = [line.replace('--platform=$BUILDPLATFORM ', '').split()[1]
                     for line in lines if line.startswith('FROM ')]
            self.assertEqual(set(bases) - {'scratch'}, {'${DEBIAN_IMAGE}'})

    @unittest.skipUnless(os.name == 'nt', 'Windows launcher')
    def test_arm64_build_and_checksum(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root / 'scripts').mkdir()
            (root / 'artifacts').mkdir()
            launcher = (ROOT / 'scripts/build-windows.ps1').read_text()
            start = launcher.index('    $docker = (Get-Command docker.exe')
            end = launcher.index('\n', start)
            launcher = launcher[:start] + "    $docker = Join-Path $root 'docker.cmd'" + launcher[end:]
            script = root / 'scripts/build-windows.ps1'
            script.write_text(launcher)
            (root / 'docker.cmd').write_text(
                '@echo off\nif "%1"=="info" (echo linux&exit /b 0)\n'
                'echo %*>>calls.txt\nexit /b 0\n')
            package = root / 'artifacts/LightDistro-arm64.iso'
            package.write_bytes(b'checksum test')
            checksum = hashlib.sha256(package.read_bytes()).hexdigest()
            package.with_suffix('.iso.sha256').write_text(f'{checksum}  {package.name}\n')

            def run():
                return subprocess.run(
                    ['powershell.exe', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File',
                     script, '-Arm64', '-DebianImage', 'local/debian:trixie'], cwd=root,
                    env=dict(os.environ, KERNEL_VERSION=''), capture_output=True)

            result = run()
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertEqual((root / 'calls.txt').read_text().strip(),
                             'build --build-arg DEBIAN_IMAGE=local/debian:trixie --platform linux/arm64 '
                             '-f builder/Dockerfile.arm64 --output type=local,dest=artifacts .')
            package.write_bytes(b'corrupt')
            self.assertIn(b'ARM64 ISO checksum failed', run().stderr)

    @unittest.skipUnless(shutil.which('awk'), 'Requires awk')
    def test_arm64_package_selection(self):
        lists = ROOT / 'config/package-lists'
        packages = subprocess.check_output(
            ['awk', '-f', ROOT / 'builder/arm64/packages.awk', *lists.glob('*.list.chroot*')],
            text=True).splitlines()
        common = (lists / 'common.list.chroot').read_text().splitlines()
        for name in [*common, 'calamares', 'xfce4', 'linux-image-arm64',
                     'grub-efi-arm64-bin', 'live-boot-initramfs-tools', 'user-setup']:
            self.assertIn(name, packages)
        self.assertFalse(any('amd64' in pkg or 'microcode' in pkg or pkg.startswith(
            ('grub-pc', 'open-vm-tools', 'firmware-', 'xserver-xorg-video-vmware')) for pkg in packages))

    @unittest.skipUnless(os.name == 'nt', 'Windows launcher')
=======
        for filename in ('Dockerfile.wsl', 'Dockerfile.kernel', 'Dockerfile'):
            lines = (ROOT / 'builder' / filename).read_text().splitlines()
            self.assertEqual(lines[0], 'ARG DEBIAN_IMAGE=debian:trixie')
            bases = [line.split()[1] for line in lines if line.startswith('FROM ')]
            self.assertEqual(set(bases) - {'scratch'}, {'${DEBIAN_IMAGE}'})

    @unittest.skipUnless(os.name == 'nt', 'Windows launcher')
>>>>>>> a691b805772ff452dffef4b62eca037d982ded6b
    def test_only_retry_docker_hub_rate_limits(self):
        # Use a fake CLI to exercise Windows PowerShell's native stderr handling.
        launcher = (ROOT / 'scripts/build-windows.ps1').read_text()
        functions = launcher[launcher.index('function Invoke-Docker {'):
                             launcher.index('function Install-LightDistroFonts')]
        with tempfile.TemporaryDirectory() as tmp:
            folder = Path(tmp)
            (folder / 'docker.cmd').write_text(
                '@echo off\necho %*>>calls.txt\n'
                'if "%2"=="--build-arg" exit /b 0\n'
                'echo %FAKE_ERROR% 1>&2\nexit /b 1\n')
            (folder / 'test.ps1').write_text(functions + """
                $ErrorActionPreference = 'Stop'
                $docker = Join-Path $PSScriptRoot 'docker.cmd'
                $DebianImage = $env:FAKE_IMAGE
                Invoke-DockerBuild --platform linux/amd64 -f builder/Dockerfile.wsl .
                Invoke-DockerBuild -f builder/Dockerfile.kernel .
            """)

            def run(error, image=''):
                log = folder / 'calls.txt'
                log.write_text('')
                result = subprocess.run(
                    ['powershell.exe', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', 'test.ps1'],
                    cwd=tmp, env=dict(os.environ, FAKE_ERROR=error, FAKE_IMAGE=image), capture_output=True)
                return result.returncode, log.read_text().splitlines()

            error = 'https://registry-1.docker.io/v2/library/debian/manifests/trixie: 429 Too Many Requests'
            code, calls = run(error)
            self.assertEqual(code, 0, calls)
            self.assertEqual(len(calls), 3)
            for call in calls[1:]:
                self.assertIn('--build-arg DEBIAN_IMAGE=public.ecr.aws/docker/library/debian:trixie', call)
            self.assertIn('--platform linux/amd64 -f builder/Dockerfile.wsl .', calls[1])
            code, calls = run('apt-get: 429 Too Many Requests')
            self.assertNotEqual(code, 0)
            self.assertEqual(len(calls), 1)
            code, calls = run(error, 'local/debian:trixie')
            self.assertEqual(code, 0)
            self.assertEqual(len(calls), 2)
            self.assertTrue(all('DEBIAN_IMAGE=local/debian:trixie' in call for call in calls))

    def test_wsl_fingerprint_covers_all_sources(self):
        sources = {'builder/Dockerfile.wsl'}
        for line in DOCKERFILE.splitlines():
            if line.startswith('COPY ') and '--from=' not in line:
                sources.update(line.split()[1:-1])
        self.assertEqual(set(INPUTS), sources)
        for source in sources:
            self.assertTrue((ROOT / source).is_file(), source)

    @unittest.skipUnless(os.name == 'nt', 'Windows launcher')
    def test_wsl_reuse_requires_matching_sources_and_archive(self):
        with tempfile.TemporaryDirectory() as tmp:
            package = Path(tmp) / 'LightDistro.wsl'
            package.write_bytes(b'fixture')
            checksum = hashlib.sha256(package.read_bytes()).hexdigest() + '  LightDistro.wsl'
            Path(str(package) + '.sha256').write_text(checksum)
            hashes = {name: hashlib.sha256((ROOT / name).read_bytes()).hexdigest() for name in INPUTS}
            inputs = ''.join(f'{digest}  {name}\n' for name, digest in hashes.items())
            manifest = Path(str(package) + '.inputs')

            def current():
                result = subprocess.check_output(
                    ['powershell.exe', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File',
                     ROOT / 'scripts/test-wsl-package.ps1', '-Package', package], cwd=ROOT, text=True)
                return result.strip()

            self.assertEqual(current(), 'False')
            manifest.write_text(f'{checksum}\n{inputs}')
            self.assertEqual(current(), 'True')
            changed = inputs.replace(hashes['config/package-lists/common.list.chroot'], '0' * 64)
            manifest.write_text(f'{checksum}\n{changed}')
            self.assertEqual(current(), 'False')
            manifest.write_text(f'other image\n{inputs}')
            self.assertEqual(current(), 'False')
            manifest.write_text(f'{checksum}\n' + inputs.splitlines()[0])
            self.assertEqual(current(), 'False')

    @unittest.skipUnless(os.name == 'posix', 'Debian shell tools')
    def test_packages_must_be_installed_in_image(self):
        with tempfile.TemporaryDirectory() as tmp:
            status = Path(tmp) / 'status'
            requested = Path(tmp) / 'packages'
            requested.write_text('# tools\ngit\nzsh\n')
            for state, expected in [('installed', 0), ('unpacked', 1), ('config-files', 1)]:
                status.write_text('Package: git\nStatus: install ok installed\n\n'
                                  f'Package: zsh\nStatus: install ok {state}\n')
                check = subprocess.run(['sh', ROOT / 'scripts/check-packages.sh', status, requested],
                                       capture_output=True, text=True)
                self.assertEqual(check.returncode, expected, check.stderr)
                if expected:
                    self.assertIn('Missing image package: zsh', check.stderr)
