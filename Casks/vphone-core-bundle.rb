cask "vphone-core-bundle" do
  version "2.19.0"
  sha256 "0a4a7c467e3907e08cb7bb476389598e9e30386568c1ebca4ba4b3fd9070fedb"

  url "https://github.com/Lakr233/vphone-cli/releases/download/#{version}/VPhone-#{version}.zip"
  name "VPhone.bundle"
  desc "Core bundle vphone-launchpad runs virtual iPhones from"
  homepage "https://github.com/Lakr233/vphone-cli"

  # Launchpad only opens under Gatekeeper when notarized and not every release
  # ships such a build, so it is pinned to the newest `-notarized` asset; this
  # is the newest bundle of that Launchpad's minor, the one it is built for.
  livecheck do
    url :url
    strategy :github_releases do |json|
      assets = json.reject { |release| release["draft"] || release["prerelease"] }
                   .flat_map { |release| release["assets"]&.map { |asset| asset["name"] } || [] }
      launchpad = assets.filter_map { |name| name[/^vphone-launchpad[._-]v?(\d+(?:\.\d+)+)-notarized\.zip$/i, 1] }
                        .max_by { |v| Version.new(v) }
      next if launchpad.nil?

      assets.filter_map { |name| name[/^VPhone[._-]v?(\d+(?:\.\d+)+)\.zip$/i, 1] }
            .select { |v| Version.new(v).major_minor == Version.new(launchpad).major_minor }
            .max_by { |v| Version.new(v) }
    end
  end

  depends_on arch: :arm64
  depends_on macos: :sequoia # macOS 15+

  # Homebrew downloads and verifies the zip; nothing of it goes on the PATH.
  # vphone-cli is the cask that puts the same bundle there for terminal use.
  stage_only true

  # Install the staged bundle into Launchpad's root-owned bundle store, laid
  # out as Launchpad's helper does (Bundles/<version>/VPhone.bundle plus a
  # receipt), and make it the default. Older bundles are kept: machines stay
  # bound to theirs. Non-fatal: never block install.
  #
  # The only literal to update on a bump is the receipt's sha256 below, which
  # is this cask's `sha256`; everything else follows `version`.
  postflight_steps do
    unless_path_exists "/Library/Application Support/vphone-launchpad/Bundles/{{version}}" do
      # Write the receipt Launchpad's helper checks. Its sha256 is the one
      # Homebrew verified the zip against; the helper verifies the cdhashes.
      run "/bin/zsh",
          args:         ["-ec", <<~'ZSH', "zsh", "{{staged_path}}", "{{version}}",
            dir=$1 version=$2 sha256=$3
            trap 'print -u2 -- "Could not install VPhone.bundle $version into Launchpad; install it from Core Bundle in the window instead."' ZERR
            cdhash() {
              /usr/bin/codesign -dvvv "$dir/VPhone.bundle/Contents/MacOS/$1" 2>&1 | /usr/bin/sed -n 's/^CDHash=//p'
            }
            cli=$(cdhash vphone-cli) vm=$(cdhash vphone-vm)
            [[ -n $cli && -n $vm ]]
            print -r -- "{
              \"cdhashes\": { \"vphone-cli\": \"$cli\", \"vphone-vm\": \"$vm\" },
              \"installedAt\": \"$(/bin/date -u +%Y-%m-%dT%H:%M:%SZ)\",
              \"sha256\": \"$sha256\",
              \"version\": \"$version\"
            }" > "$dir/receipt.json"
          ZSH
                         "0a4a7c467e3907e08cb7bb476389598e9e30386568c1ebca4ba4b3fd9070fedb"],
          must_succeed: false
      if_path_exists "receipt.json" do
        run "/bin/mkdir",
            args:         ["-p", "/Library/Application Support/vphone-launchpad/Bundles/{{version}}"],
            sudo:         true,
            must_succeed: false
        run "/usr/bin/ditto",
            args: ["{{staged_path}}/VPhone.bundle",
                   "/Library/Application Support/vphone-launchpad/Bundles/{{version}}/VPhone.bundle"],
            sudo: true, must_succeed: false
        # The staged copy carries Homebrew's quarantine, which ditto keeps (even
        # with --noqtn); what the store holds is executed, not opened.
        run "/usr/bin/xattr",
            args: ["-dr", "com.apple.quarantine",
                   "/Library/Application Support/vphone-launchpad/Bundles/{{version}}/VPhone.bundle"],
            sudo: true, must_succeed: false
        run "/bin/cp",
            args: ["{{staged_path}}/receipt.json",
                   "/Library/Application Support/vphone-launchpad/Bundles/{{version}}/receipt.json"],
            sudo: true, must_succeed: false
        run "/usr/sbin/chown",
            args: ["-R", "root:wheel", "/Library/Application Support/vphone-launchpad/Bundles/{{version}}"],
            sudo: true, must_succeed: false
      end
      remove "receipt.json"
    end

    if_path_exists "/Library/Application Support/vphone-launchpad/Bundles/{{version}}/receipt.json" do
      run "/usr/bin/defaults",
          args:           ["write", "com.vphone.launchpad", "VPhoneLaunchpadActiveBundleVersion", "{{version}}"],
          writable_paths: ["~/Library/Preferences"]
    end
  end

  caveats <<~EOS
    VPhone.bundle #{version} is installed into vphone-launchpad's bundle store
    and made the default. Upgrading adds newer bundles; old ones are kept, as
    machines are bound to them, and uninstalling keeps the store:
    `brew uninstall --zap vphone-launchpad` removes it.
  EOS
end
