"""Inspect CLI delivery contents without unpacking or executing the candidate."""
import hashlib
from pathlib import Path
import re
import sys
import tarfile

tag, location = sys.argv[1:]
if not re.fullmatch(r'v[0-9]+\.[0-9]+\.[0-9]+', tag):
    sys.exit("Invalid tag")
root = Path(location)
archive = root / f'rookway-cli-{tag}.tar.gz'
manifest = root / 'SHA256SUMS'
if root.is_symlink() or set(root.iterdir()) != {manifest, archive} or any(
        p.is_symlink() or not p.is_file() for p in (manifest, archive)):
    sys.exit("Unexpected delivery files")
digest = hashlib.sha256(archive.read_bytes()).hexdigest()
if manifest.read_bytes() != f'{digest}  {archive.name}\n'.encode():
    sys.exit("Checksum mismatch")
required = {'rookway-cli/' + p for p in (
    'install.sh', 'rookway', 'LICENSE', 'NOTICE.md', 'SECURITY.md', 'network-audit.py',
    'scripts/verify-anthropic-guard.sh', 'scripts/flow_probe.py', 'README.md', 'CHANGELOG.md')}
with tarfile.open(archive, 'r:gz') as bundle:
    for entry in bundle:
        if entry.isdir() and entry.name in ('rookway-cli', 'rookway-cli/scripts'):
            continue
        if not entry.isfile() or entry.name not in required:
            sys.exit("Unexpected archive member")
        required.remove(entry.name)
        if entry.name == 'rookway-cli/rookway':
            if f'PRODUCT_VERSION="{tag[1:]}"'.encode() not in bundle.extractfile(entry).read().splitlines():
                sys.exit("Version mismatch")
if required:
    sys.exit("Missing CLI files")
print(f'Checked {tag} {digest}')
