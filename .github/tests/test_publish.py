"""Exercise the actual release script with a local Git remote and offline asset store."""
import hashlib
import os
from pathlib import Path
import subprocess
import tempfile
import unittest

SCRIPT = Path(__file__).resolve().parents[1] / 'publish-cli.sh'


class Publish(unittest.TestCase):
    def test_interrupted_download_and_replay(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            repo = root / 'repo'
            repo.mkdir()
            env = dict(os.environ, PATH=tmp + ':' + os.environ['PATH'], RUNNER_TEMP=tmp,
                       GIT_CONFIG_GLOBAL=os.devnull, GIT_CONFIG_NOSYSTEM='1')
            def run(*args, success=True):
                r = subprocess.run(args, cwd=repo, env=env, capture_output=True, text=True)
                self.assertEqual(r.returncode == 0, success, r.stderr)
                return r.stdout.strip()
            run('git', 'init', '--bare', '-b', 'main', '../remote')
            run('git', 'init', '-b', 'main')
            run('git', 'remote', 'add', 'origin', '../remote')
            (repo / 'README.md').write_text('Download v1.0.0\n')
            (repo / 'install.sh').write_text('tag=v1.0.0\nsha256=old\n')
            run('git', 'add', '.')
            run('git', '-c', 'user.name=test', '-c', 'user.email=test@example.org', 'commit', '-m', 'base')
            run('git', 'push', 'origin', 'main')
            base = run('git', 'rev-parse', 'HEAD')
            assets = root / 'assets'
            assets.mkdir()
            name = 'rookway-cli-v1.1.0.tar.gz'
            (assets / name).write_bytes(b'fixture')
            (assets / 'SHA256SUMS').write_text(hashlib.sha256(b'fixture').hexdigest() + '  ' + name + '\n')
            stub = '''#!/usr/bin/env python3
import hashlib, json, sys, shutil, os
from pathlib import Path
root = Path(os.environ['RUNNER_TEMP'])
store = root / 'store'
draft = not (root / 'published').exists()
if sys.argv[0].endswith('curl'):
    if not (root / 'online').exists():
        sys.exit(1)
    shutil.copy(store / Path(sys.argv[-1]).name, sys.argv[-1])
elif sys.argv[2] == 'create':
    store.mkdir()
elif sys.argv[2] == 'upload':
    if not draft:
        sys.exit(1)
    for item in sys.argv[-2:]:
        shutil.copy(item, store)
elif sys.argv[2] == 'edit':
    (root / 'published').touch()
elif not store.exists():
    sys.exit(1)
elif sys.argv[-1] == '.isDraft':
    print(json.dumps(draft))
else:
    print(json.dumps(dict(isPrerelease=False, assets=[
        dict(name=p.name, digest='sha256:'+hashlib.sha256(p.read_bytes()).hexdigest()) for p in store.iterdir()])))
'''
            for tool in ('curl', 'gh'):
                (root / tool).write_text(stub)
                (root / tool).chmod(0o755)
            cmd = ['bash', SCRIPT, 'v1.1.0', assets]
            run(*cmd, success=False)
            self.assertTrue((root / 'published').exists())
            self.assertEqual(run('git', 'rev-parse', 'origin/main'), base)
            run('git', 'switch', '--detach', 'origin/main')
            (root / 'online').touch()
            run(*cmd)
            run(*cmd)
            self.assertEqual(run('git', 'rev-parse', 'origin/main'), run('git', 'rev-parse', 'v1.1.0^{commit}'))
            self.assertIn('tag=v1.1.0', run('git', 'show', 'origin/main:install.sh'))
