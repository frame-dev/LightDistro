"""Prepare offline bootloader configuration; binaries are already in the image."""
from pathlib import Path
import libcalamares

def run():
    root = Path(libcalamares.globalstorage.value('rootMountPoint'))
    if not root.is_absolute() or root == Path('/'):
        return ('Invalid installation target', 'Refusing to modify the live system.')
    grub = root / 'etc/default/grub'
    with grub.open('a') as stream:
        stream.write('\nGRUB_DISTRIBUTOR="LightDistro"\nGRUB_DISABLE_OS_PROBER=true\n')
    # The encrypted-root key may be embedded by luksbootkeyfile.
    permissions = root / 'etc/initramfs-tools/conf.d/lightdistro-permissions'
    permissions.write_text('UMASK=0077\n')
    return None
