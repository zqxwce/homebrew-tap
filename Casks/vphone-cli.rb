cask "vphone-cli" do
  version "3.2.0"
  sha256 "0bb2c0a91ec55026042dea2340941bd7f25320bd8600fe9b44c79d5d58f8c58d"

  url "https://github.com/Lakr233/vphone-cli/releases/download/#{version}/VPhone-#{version}.zip"
  name "VPhone.bundle"
  desc "Core bundle for booting virtual iPhones: vphone-cli, vphone-hv"
  homepage "https://github.com/Lakr233/vphone-cli"

  livecheck do
    url :url
    strategy :github_latest
  end

  conflicts_with cask: "zqxwce/tap/vphone-cli-legacy"
  depends_on arch: :arm64
  depends_on macos: :sequoia # macOS 15+

  # VPhone.bundle is not an app, so it stays in the Caskroom; only its
  # executables are linked onto the PATH. They resolve their frameworks and
  # resources through the symlink, so the bundle must stay intact.
  binary "VPhone.bundle/Contents/MacOS/vphone-cli"
  binary "VPhone.bundle/Contents/MacOS/vphone-hv"

  # The bundle is ad-hoc signed (not notarized), so quarantined executables are
  # refused by Gatekeeper. Use the absolute Apple xattr — a shadowing `xattr`
  # without `-r` may be earlier on PATH. Non-fatal: never block install.
  postflight_steps do
    run "/usr/bin/xattr",
        args:         ["-r", "-d", "com.apple.quarantine", "{{staged_path}}/VPhone.bundle"],
        must_succeed: false,
        print_stderr: false
  end

  zap trash: [
    "~/.vphone",
    "~/Library/Preferences/com.vphone.bundle.plist",
  ]

  caveats <<~EOS
    This installs VPhone.bundle for terminal use. vphone-launchpad keeps its
    own copies of the bundle and does not use this one.

    vphone 3 runs guests in vphone-hv on Hypervisor.framework, so SIP stays
    enabled and nothing is changed in Recovery. vphone #{version} needs an
    Apple M2 or newer and macOS 15.2 or newer; check this Mac with:
         vphone-cli host preflight

    VMs created by 1.x need vphone-cli-legacy. VMs live under ~/.vphone.

    Full guide: https://github.com/Lakr233/vphone-cli/blob/main/Documents/en/get-started/host-setup.md
  EOS
end
