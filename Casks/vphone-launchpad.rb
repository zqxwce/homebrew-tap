cask "vphone-launchpad" do
  # Only notarized Launchpad builds open under Gatekeeper and not every
  # release ships one, so this is pinned to the newest `-notarized` asset.
  version "3.3.0"
  sha256 "e8f60e598b07a4e6261470b11fb85a2cc95e782c84552cf45bfdefed72520caf"

  url "https://github.com/Lakr233/vphone-cli/releases/download/#{version}/vphone-launchpad-#{version}-notarized.zip"
  name "vphone Launchpad"
  desc "Create, manage and run virtual iPhones"
  homepage "https://github.com/Lakr233/vphone-cli"

  livecheck do
    url :url
    strategy :github_releases do |json|
      assets = json.reject { |release| release["draft"] || release["prerelease"] }
                   .flat_map { |release| release["assets"]&.map { |asset| asset["name"] } || [] }
      assets.filter_map { |name| name[/^vphone-launchpad[._-]v?(\d+(?:\.\d+)+)-notarized\.zip$/i, 1] }
            .max_by { |v| Version.new(v) }
    end
  end

  depends_on arch: :arm64
  # The Core Bundle Launchpad runs machines from. Homebrew downloads and
  # verifies it, and that cask installs it into Launchpad's bundle store.
  depends_on cask: "zqxwce/tap/vphone-core-bundle"
  depends_on macos: :sequoia # macOS 15+

  app "vphone-launchpad.app"
  binary "#{appdir}/vphone-launchpad.app/Contents/MacOS/vphone-launchpad-cli"

  # Install Launchpad's privileged helper as its SMJobBless call does (the app's
  # helper binary plus its embedded launchd plist with Program added), so Host
  # Setup does not have to after every install and upgrade. Non-fatal: never
  # block install.
  postflight_steps do
    write_file "com.vphone.launchpad.helper.plist", <<~XML
      <?xml version="1.0" encoding="UTF-8"?>
      <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
      <plist version="1.0">
      <dict>
        <key>Label</key>
        <string>com.vphone.launchpad.helper</string>
        <key>MachServices</key>
        <dict>
          <key>com.vphone.launchpad.helper</key>
          <true/>
        </dict>
        <key>Program</key>
        <string>/Library/PrivilegedHelperTools/com.vphone.launchpad.helper</string>
        <key>ProgramArguments</key>
        <array>
          <string>/Library/PrivilegedHelperTools/com.vphone.launchpad.helper</string>
        </array>
      </dict>
      </plist>
    XML
    run "/bin/launchctl",
        args:         ["bootout", "system/com.vphone.launchpad.helper"],
        sudo:         true,
        must_succeed: false,
        print_stderr: false
    run "/usr/bin/install",
        args:         ["-o", "root", "-g", "wheel", "-m", "0544",
                       "{{appdir}}/vphone-launchpad.app/Contents/Library/LaunchServices/com.vphone.launchpad.helper",
                       "/Library/PrivilegedHelperTools/com.vphone.launchpad.helper"],
        sudo:         true,
        must_succeed: false
    run "/usr/bin/install",
        args:         ["-o", "root", "-g", "wheel", "-m", "0644",
                       "{{staged_path}}/com.vphone.launchpad.helper.plist",
                       "/Library/LaunchDaemons/com.vphone.launchpad.helper.plist"],
        sudo:         true,
        must_succeed: false
    run "/bin/launchctl",
        args:         ["bootstrap", "system", "/Library/LaunchDaemons/com.vphone.launchpad.helper.plist"],
        sudo:         true,
        must_succeed: false
    remove "com.vphone.launchpad.helper.plist"
  end

  uninstall launchctl: "com.vphone.launchpad.helper",
            quit:      "com.vphone.launchpad",
            delete:    "/Library/PrivilegedHelperTools/com.vphone.launchpad.helper"

  zap trash: [
    "/Library/Application Support/vphone-launchpad",
    "~/Library/Application Support/vphone-launchpad",
    "~/Library/Caches/com.vphone.launchpad",
    "~/Library/HTTPStorages/com.vphone.launchpad",
    "~/Library/Logs/vphone-launchpad",
    "~/Library/Preferences/com.vphone.launchpad.plist",
  ]

  caveats <<~EOS
    On first launch, grant Developer Tools access in Host Setup. This cask
    installs Launchpad's helper itself.

    VPhone.bundle comes from the vphone-core-bundle cask, which Homebrew
    installs with this one and which makes it Launchpad's default.

    vphone #{version} needs macOS 15.2 or newer; SIP stays enabled. After an
    upgrade to a new series (major.minor), a machine starts only once bound to
    a bundle of that series; for each stopped machine:
         vphone-launchpad-cli vm set-bundle <name> <version> --update-environment
  EOS
end
