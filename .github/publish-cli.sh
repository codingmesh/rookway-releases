#!/bin/bash
# Run on the public default branch. Only install.sh and README.md go into main.
set -euo pipefail
tag=${1:?Missing release tag}
dir=${2:?Missing release files}
[[ $tag =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]]
repo=codingmesh/rookway-releases
name="rookway-cli-$tag.tar.gz"
(cd "$dir" && sha256sum "$name" | cmp - SHA256SUMS)
hash=$(cut -d' ' -f1 "$dir/SHA256SUMS")
current=$(sed -n 's/^tag=//p' install.sh)
[[ $current =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]]
if [[ $(printf '%s\n' "$tag" "$current" | sort -V | tail -1) != "$tag" ]]; then
  echo "Refusing to downgrade $current to $tag" >&2
  exit 1
fi
git config user.name 'github-actions[bot]'
git config user.email '41898282+github-actions[bot]@users.noreply.github.com'
if [[ "$tag" != "$current" ]]; then
  python3 - "$current" "$tag" "$hash" <<'PYTHON'
from pathlib import Path
import re, sys
current, tag, digest = sys.argv[1:]
p = Path("README.md")
s = p.read_text()
if current not in s:
    sys.exit("Missing current release in README")
p.write_text(s.replace(current, tag))
p = Path("install.sh")
s = p.read_text()
for key, value in (("tag", tag), ("sha256", digest)):
    s, count = re.subn("^" + key + "=.*$", key + "=" + value, s, flags=re.M)
    if count != 1:
        sys.exit("Unexpected installer format")
p.write_text(s)
PYTHON
  bash -n install.sh
  git add README.md install.sh
  if git rev-parse --verify --quiet "refs/tags/$tag" >/dev/null; then
    # A retry must point at exactly the expected installer update.
    test "$(git rev-parse "$tag^1")" = "$(git rev-parse HEAD)"
    test "$(git rev-parse "$tag^{tree}")" = "$(git write-tree)"
    git restore --staged --worktree README.md install.sh
  else
    git commit -m "release: pin Rookway CLI $tag"
    git tag -a "$tag" -m "Rookway CLI $tag"
    git push origin "refs/tags/$tag"
  fi
fi
git show "$tag:install.sh" | grep -Fx "tag=$tag"
git show "$tag:install.sh" | grep -Fx "sha256=$hash"
if ! gh release view "$tag" --repo "$repo" >/dev/null 2>&1; then
  gh release create "$tag" --repo "$repo" --verify-tag --draft \
    --title "Rookway CLI $tag" --notes "Standalone macOS CLI. [Installation and upgrade guide](https://github.com/$repo/blob/$tag/README.md#install-on-macos)." \
    --latest=false
fi
# A draft can be resumed after an interrupted upload. Never overwrite published assets.
draft=$(gh release view "$tag" -R "$repo" --json isDraft --jq .isDraft)
if [[ $draft == true ]]; then
  gh release upload "$tag" -R "$repo" --clobber "$dir/$name" "$dir/SHA256SUMS"
fi
gh release view "$tag" -R "$repo" --json assets,isPrerelease > "$RUNNER_TEMP/release.json"
python3 - "$dir" "$name" "$RUNNER_TEMP/release.json" <<'PY'
import hashlib, json, sys
from pathlib import Path
release = json.loads(Path(sys.argv[3]).read_text())
expected = {name: 'sha256:' + hashlib.sha256((Path(sys.argv[1])/name).read_bytes()).hexdigest()
            for name in (sys.argv[2], 'SHA256SUMS')}
if release['isPrerelease'] or {a['name']: a['digest'] for a in release['assets']} != expected:
    sys.exit("Unexpected release metadata")
PY
if [[ $draft == true ]]; then gh release edit "$tag" -R "$repo" --draft=false --latest; fi
for asset in "$name" SHA256SUMS; do
  curl -qfsSL --retry 4 --retry-all-errors --max-time 60 --proto '=https' \
    "https://github.com/$repo/releases/download/$tag/$asset" -o "$RUNNER_TEMP/$asset"
  cmp "$dir/$asset" "$RUNNER_TEMP/$asset"
done
if [[ $tag != "$current" ]]; then
  git merge --ff-only "$tag"
  git push origin HEAD:main
fi
git show "$tag:install.sh" | cmp - install.sh
echo "Verified public CLI $tag"
