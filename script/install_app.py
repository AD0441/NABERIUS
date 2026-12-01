#!/usr/bin/env python3
"""Install a verified Naberius bundle transactionally; never kill the user's app."""
from pathlib import Path
import hashlib
import json
import plistlib
import shutil
import subprocess
import sys
import uuid


def running():
    return subprocess.run(['/usr/bin/pgrep', '-x', 'Naberius'], stdout=subprocess.DEVNULL).returncode == 0


def verify(app):
    subprocess.run(['/usr/bin/codesign', '--verify', '--deep', '--strict', str(app)], check=True)
    info = plistlib.loads((app / 'Contents/Info.plist').read_bytes())
    if info.get('CFBundleIdentifier') != 'cl.sebastianpasten.Naberius':
        raise RuntimeError('El bundle no corresponde a Naberius.')
    engine = app / 'Contents/Resources/Engine'
    manifest = json.loads((engine / 'manifest.json').read_text())
    if hashlib.sha256((engine / 'tectonic').read_bytes()).hexdigest() != manifest['sha256']:
        raise RuntimeError('El motor no coincide con su manifiesto.')
    return info


def install(source, destination):
    source = source.resolve(strict=True)
    if destination.name != 'Naberius.app' or destination.is_symlink():
        raise RuntimeError('El destino debe ser un bundle Naberius.app directo.')
    info = verify(source)
    if running():
        raise RuntimeError('Cierra Naberius para conservar su recuperación antes de actualizar. El paquete ya está preparado.')
    destination.parent.mkdir(parents=True, exist_ok=True)
    stage = destination.parent / ('.Naberius-install-' + uuid.uuid4().hex + '.app')
    backup = None
    installed = False
    try:
        subprocess.run(['/usr/bin/ditto', '--norsrc', '--noextattr', str(source), str(stage)], check=True)
        verify(stage)
        if running():
            raise RuntimeError('Naberius se abrió durante la instalación; no se reemplazó.')
        if destination.exists():
            old = plistlib.loads((destination / 'Contents/Info.plist').read_bytes())
            if old.get('CFBundleIdentifier') != 'cl.sebastianpasten.Naberius':
                raise RuntimeError('El destino contiene otra aplicación.')
            trash = Path.home() / '.Trash'
            trash.mkdir(exist_ok=True)
            backup = trash / ('Naberius-' + old.get('CFBundleShortVersionString', 'anterior') + '-' + uuid.uuid4().hex[:8] + '.app')
            destination.rename(backup)
        stage.rename(destination)
        installed = True
        verify(destination)
    except BaseException:
        if installed:
            shutil.rmtree(destination)
        if backup is not None and backup.exists():
            backup.rename(destination)
        raise
    finally:
        if stage.exists():
            shutil.rmtree(stage)
    print(json.dumps({'installed': str(destination), 'version': info['CFBundleShortVersionString'], 'build': info['CFBundleVersion'], 'previous': str(backup) if backup else None}, ensure_ascii=False))


if __name__ == '__main__':
    if len(sys.argv) != 3:
        raise SystemExit('Uso: install_app.py origen.app destino/Naberius.app')
    install(Path(sys.argv[1]), Path(sys.argv[2]).absolute())
