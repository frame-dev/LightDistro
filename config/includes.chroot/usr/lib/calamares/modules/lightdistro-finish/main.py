"""Remove live-only launchers and restore network repositories in the target."""
from pathlib import Path
import libcalamares

def run():
    root = Path(libcalamares.globalstorage.value('rootMountPoint'))
    if not root.is_absolute() or root == Path('/'):
        return ('Invalid installation target', 'Refusing to modify the live system.')
    paths = [
        'etc/xdg/autostart/lightdistro-welcome.desktop',
        'etc/skel/Desktop/install-lightdistro.desktop',
        'usr/share/applications/install-lightdistro.desktop',
        'usr/local/bin/install-lightdistro',
        'usr/local/bin/lightdistro-welcome',
    ]
    # Users are created from /etc/skel before this cleanup runs.
    paths += [str(p.relative_to(root)) for p in (root / 'home').glob('*/Desktop/install-lightdistro.desktop')]
    for name in paths:
        (root / name).unlink(missing_ok=True)
    # Live-config generates these at boot, so they should not be in squashfs.
    # Remove known live-only leftovers defensively without touching user choices.
    for name in ['etc/sudoers.d/live', 'etc/lightdm/lightdm.conf.d/live.conf',
                 'etc/lightdm/lightdm.conf.d/99-live.conf']:
        (root / name).unlink(missing_ok=True)
    sources = 'main contrib non-free non-free-firmware'
    (root / 'etc/apt/sources.list').write_text(
        f'deb https://deb.debian.org/debian trixie {sources}\n'
        f'deb-src https://deb.debian.org/debian trixie {sources}\n'
        f'deb https://deb.debian.org/debian trixie-updates {sources}\n'
        f'deb https://security.debian.org/debian-security trixie-security {sources}\n')
    for path in (root / 'etc/apt/sources.list.d').glob('*'):
<<<<<<< HEAD
        if path.name in ('lightdistro-virtualbox.sources', 'lightdistro-vscodium.sources'):
            continue
=======
        if path.name == 'lightdistro-virtualbox.sources':
            continue  # Keep the signed update source for the installed guest tools.
>>>>>>> a691b805772ff452dffef4b62eca037d982ded6b
        if path.suffix in ('.list', '.sources'):
            path.unlink()
    return None
