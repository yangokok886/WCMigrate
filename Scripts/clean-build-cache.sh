#!/bin/bash
# Remove only this project's known generated caches. Keep toolchains, SDK links,
# the reusable device build, IPA files, logs, screenshots and diagnostic evidence.
set -euo pipefail
cd "$(dirname "$0")/.."
python3 - <<'PY'
from pathlib import Path
import shutil
import errno

def remove_cache(path):
    for attempt in range(3):
        try:
            shutil.rmtree(path)
            return
        except FileNotFoundError:
            return
        except OSError as error:
            if error.errno != errno.ENOTEMPTY or attempt == 2:
                raise
root = Path.cwd()
build = root / 'build'
removed = []
if build.is_dir():
    for entry in build.iterdir():
        name = entry.name
        generated = (
            name.startswith(('DerivedData-', 'derived-data-', 'sdk26-device-'))
            or name.endswith(('.xcresult', '-derived'))
            or name in {'staging-simulator', 'simulator', 'disclaimer-sim',
                        'sdk26-probe', 'sdk26-package', 'sdk26-package-identity-final',
                        'sdk26-sdkroot', 'sdk26-registered'}
        )
        if generated and entry.is_dir() and not entry.is_symlink():
            remove_cache(entry)
            removed.append(name)
cache = root / '.build'
if cache.is_dir() and not cache.is_symlink():
    remove_cache(cache)
    removed.append('.build')
print(f'Removed {len(removed)} generated cache directories. Kept .tooling, build/sdk26-device, IPAs and logs.')
PY
