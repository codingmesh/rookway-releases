# Rookway releases

Rookway for macOS and the standalone CLI are distributed here. The desktop source is private.

## Rookway for macOS · 0.29.0 preview

[Download DMG](https://github.com/codingmesh/rookway-releases/releases/download/rookway-v0.29.0/Rookway.dmg) · [Full PKG](https://github.com/codingmesh/rookway-releases/releases/download/rookway-v0.29.0/Rookway.pkg) · [Checksums and installation notes](https://github.com/codingmesh/rookway-releases/releases/tag/rookway-v0.29.0)

Apple silicon, macOS 13 or later. **Requires an existing license.** No checkout or trial is available. This preview has no Developer ID signature or Apple notarization. Gatekeeper may block it. Keep system security enabled.

Install the disk image by dragging the app to Applications. Eject the disk image, open the installed copy, activate and choose Set Up. The full installer stages the helper for you. Both paths require administrator approval to enable protection. An independent CLI service must be removed first. Back up settings before switching.

The client and service verify signed Keygen machine files independently. Checks use your license and a product-specific device fingerprint. Offline access is limited to seven days or the license expiry, whichever comes first. **Expiry can allow direct connections.** Uninstall the service before deleting the app.

## Standalone CLI download

[Download Rookway CLI](https://github.com/codingmesh/rookway-releases/releases/tag/v0.3.1) · [Release history](https://github.com/codingmesh/rookway-releases/releases)

## Rookway CLI

Rookway CLI uses PF and launchd to block new direct connections from
physical network interfaces to Anthropic's documented API endpoints and the
observed OpenAI API addresses. Other public IPv6 traffic remains subject to the existing network policy.

### Upgrading from 0.2.0 or earlier

Save your settings first. Remove the old service using its original command, `sudo /usr/local/sbin/claude-killswitch uninstall`, before installing 0.3.0 or later. Protection can lapse during this switch. For an existing desktop installation, use the matching installer in the app. Both clients manage the same service.

## Install on macOS

Run as a regular user. The installer downloads v0.3.1 over HTTPS, verifies the
archive against its pinned SHA-256 digest, and asks for administrator access
when applying the configuration. It uses tools shipped with macOS.

```sh
installer=$(curl -qfsSL https://raw.githubusercontent.com/codingmesh/rookway-releases/main/install.sh) && test -n "$installer" && /bin/bash -c "$installer"
```

To review the script first or pin the installer itself, download it from the
[v0.3.1 tag](https://github.com/codingmesh/rookway-releases/blob/v0.3.1/install.sh).
The [release](https://github.com/codingmesh/rookway-releases/releases/tag/v0.3.1)
also contains the archive and its checksum manifest.

### Preflight and automation

Append `-- --check` to the command to verify the archive and check local
prerequisites without changing the firewall. For managed machines, append
`-- --non-interactive` to use existing non-interactive sudo authorization.
A missing authorization fails the command. The shell starts the installer only
after the download completes successfully.

### Status and uninstall

```sh
sudo /usr/local/sbin/rookway status
sudo /usr/local/sbin/rookway uninstall
```

For updates within the new service identity, use the same install command. To run the shipped
acceptance tools, download and verify the release archive and see its README.
The tested scope is direct TCP 443 to the current IPv4 and native IPv6
addresses of api.anthropic.com, with an ordinary connection on the physical
interface as a control. Live NAT64 and UDP/QUIC acceptance are outside that
result. The guard does not select a proxy exit or change DNS.

OpenAI coverage is limited to two observed IPv4 addresses and two observed
IPv6 addresses for api.openai.com, plus known NAT64 mappings. Future DNS
answers may differ. Any service on the same IP addresses is subject to the
same rule. This is not full coverage for ChatGPT or all OpenAI API endpoints.

## License and upstream

The published archive includes the upstream MIT license, copyright notice and
attribution. The upstream baseline is
[W0gdx/claude-killswitch-macos v1.0.4](https://github.com/W0gdx/claude-killswitch-macos/tree/b9ff522e6de3ce3f0722effc35359831ced05bfa).
See [LICENSE](LICENSE).
