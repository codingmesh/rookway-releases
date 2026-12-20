#!/bin/bash
# Download and verify the published Rookway CLI installer.
set -euo pipefail
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
umask 077

usage() { echo "Usage: bash install.sh [--check] [--non-interactive]"; }
for option in "$@"; do
  case "$option" in
    --check|--non-interactive) ;;
    --help|-h) usage; exit 0 ;;
    *) usage >&2; exit 2 ;;
  esac
done

[[ $(uname -s) == Darwin ]] || { echo "macOS is required." >&2; exit 1; }
[[ $EUID != 0 ]] || { echo "Run as a regular user. The installer requests sudo locally." >&2; exit 1; }

tag=v0.3.0
sha256=6f307ba04a9a7b2ca18428eb4b2773488b54416705bbdb03a7a827e5033282ca
archive="rookway-cli-$tag.tar.gz"
url="https://github.com/codingmesh/rookway-releases/releases/download/$tag/$archive"
# A fresh service identifier cannot replace an older installation in place.
case " $* " in
  *" --check "*) ;;
  *)
    if [[ -e /Library/LaunchDaemons/io.github.claude-killswitch.macos.plist ||
          -e /etc/pf.anchors/io.github.claude-killswitch.macos ]]; then
      echo "Remove the old service with its original uninstaller before installing Rookway CLI." >&2
      exit 1
    fi ;;
esac
work=$(mktemp -d)
trap '/bin/rm -r -- "$work"' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
/usr/bin/curl --disable --fail --silent --show-error --location \
  --proto '=https' --proto-redir '=https' --connect-timeout 15 --max-time 120 \
  --output "$work/$archive" "$url"
cd "$work"
printf '%s  %s\n' "$sha256" "$archive" | /usr/bin/shasum -a 256 -c -
/usr/bin/tar -xzf "$archive"
./rookway-cli/install.sh "$@"
