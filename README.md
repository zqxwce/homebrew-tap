# zqxwce/homebrew-tap

Homebrew tap for the vPhone tools — boot and manage virtual iPhones via Apple's
Virtualization.framework.

## vphone-launchpad

[Launchpad](https://github.com/Lakr233/vphone-cli) — the macOS app that creates,
manages and runs virtual iPhones.

```bash
brew install zqxwce/tap/vphone-launchpad
```

The cask tracks the newest **notarized** Launchpad (not every release ships
one; a non-notarized build will not open) and puts `vphone-launchpad-cli` on
your PATH. It also installs Launchpad's privileged helper; granting Developer
Tools access in Host Setup is still done in the app on first launch.
It depends on `vphone-core-bundle`, which Homebrew installs along with it.

## vphone-core-bundle

The `VPhone.bundle` Launchpad runs machines from — the newest release, which
can be newer than the notarized Launchpad (Launchpad only requires a minimum
bundle version).

```bash
brew install zqxwce/tap/vphone-core-bundle
```

Nothing goes on your PATH: Homebrew downloads and verifies the bundle, and the
cask installs it into Launchpad's bundle store as the default. Upgrading adds
newer bundles and keeps the old ones, as machines stay bound to theirs.

Homebrew loads a cask from a third-party tap only once you trust it, so this
one needs `brew trust --cask zqxwce/tap/vphone-core-bundle` (or `brew trust
zqxwce/tap`) before it installs with Launchpad.

## vphone-cli

`VPhone.bundle` — the core bundle that Launchpad drives, for terminal use.

```bash
brew install zqxwce/tap/vphone-cli
```

The bundle stays in the Caskroom; `vphone-cli`, `vphone-vm` and
`vphone-escalator` from its `Contents/MacOS/` are linked onto your PATH.
Relaxing SIP/AMFI is a manual step — see the cask caveats and the
[host setup guide](https://github.com/Lakr233/vphone-cli/blob/main/Documents/Guides/host-setup.md).

## vphone-cli-legacy

The 1.x `vphone-cli.app` (1.0.14). VMs created by 1.x do not start in 2.x.

```bash
brew install zqxwce/tap/vphone-cli-legacy
```

It conflicts with `vphone-cli` (both provide the `vphone-cli` command).

## vphone-ws

[`vphone-ws`](https://github.com/zqxwce/vphone-ws) — vPhone Workstation, the
native macOS GUI front-end for `vphone-cli`.

```bash
brew install zqxwce/tap/vphone-ws
```

It depends on `vphone-cli-legacy`, so Homebrew installs that automatically as
part of the same command.

> **Note — Apple quarantine.** The app is ad-hoc signed (not notarized), so under
> Homebrew's quarantine flag macOS refuses to open it with the "'vphone-ws.app'
> is damaged and can't be opened" Gatekeeper error. Homebrew has since removed
> the `--no-quarantine` install flag, so the cask includes a `postflight` script
> that clears the `com.apple.quarantine` attribute on install, letting the app
> launch normally.
