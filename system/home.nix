{ pkgs, lib, config, ... }:

let
  obozUrl = "https://oboz.talent.edu.pl";
  wyzwUrl = "https://wyzwania.programuj.edu.pl";
  cppKeyWhen = "(editorLangId == c || editorLangId == cpp || !editorTextFocus) && !inDebugMode";
  cCppCompileRun = pkgs.vscode-utils.buildVscodeMarketplaceExtension {
    mktplcRef = {
      publisher = "danielpinto8zz6";
      name = "c-cpp-compile-run";
      version = "1.0.92";
    };
    vsix = pkgs.fetchurl {
      name = "danielpinto8zz6-c-cpp-compile-run-1.0.92.vsix";
      url = "https://open-vsx.org/api/danielpinto8zz6/c-cpp-compile-run/1.0.92/file/danielpinto8zz6.c-cpp-compile-run-1.0.92.vsix";
      hash = "sha256-PFw+ANPiduRhNRTuEFm1aPUOTtSUtlpqFLajCx1+GUQ=";
    };
    nativeBuildInputs = [ pkgs.jq ];
    postPatch = ''
      jq --arg when '${cppKeyWhen}' \
        '.contributes.keybindings = [{ key: "f5", command: "extension.Debug", when: $when }]
          | .contributes.menus."editor/title/run" |= map(select(.command != "extension.CompileRun"))' \
        package.json > package.json.new
      mv package.json.new package.json
      substituteInPlace dist/extension.js \
        --replace-fail 'showAll(){this.statusBarItems.forEach(e=>e.show())}' 'showAll(){}'
    '';
  };
  cppDebug = pkgs.vscode-utils.buildVscodeMarketplaceExtension {
    mktplcRef = {
      publisher = "KylinIdeTeam";
      name = "cppdebug";
      version = "0.4.0";
    };
    vsix = pkgs.fetchurl {
      name = "KylinIdeTeam-cppdebug-0.4.0-linux-x64.vsix";
      url = "https://open-vsx.org/api/KylinIdeTeam/cppdebug/linux-x64/0.4.0/file/KylinIdeTeam.cppdebug-0.4.0@linux-x64.vsix";
      hash = "sha256-BJFnl7SNQ0ml8bB0KRNrwXGMRZK1AdpTwH5um6Mjd1o=";
    };
    nativeBuildInputs = [ pkgs.autoPatchelfHook ];
    buildInputs = [ (lib.getLib pkgs.stdenv.cc.cc) pkgs.zlib ];
    autoPatchelfIgnoreMissingDeps = [ "liblttng-ust.so.0" ];
  };
  codeRunner = pkgs.vscode-extensions.formulahendry.code-runner.overrideAttrs (old: {
    nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [ pkgs.jq ];
    postPatch = (old.postPatch or "") + ''
      jq --arg when '${cppKeyWhen}' \
        '.contributes.keybindings |= map(select(.command != "code-runner.run")) + [{ key: "ctrl+f5", command: "code-runner.run", when: $when }]' \
        package.json > package.json.new
      mv package.json.new package.json
    '';
  });
  vscodiumDefaultSettings = (pkgs.formats.json { }).generate "vscodium-default-settings" {
    "workbench.startupEditor" = "none";
    "workbench.tips.enabled" = false;
    "files.defaultLanguage" = "cpp";
    "files.autoSave" = "onFocusChange";
    "extensions.ignoreRecommendations" = true;
    "editor.inlayHints.enabled" = "off";
  };
in
{
  home-manager.useGlobalPkgs = true;
  # For lib.hm
  home-manager.users.user = {lib, ...}: {
    # Lista zmienionych rzeczy:
    # geany: xterm --> xfce4-term; colorscheme'y; -std=c++17 przy kompilacji.
    home.activation.copyGeanyConfig = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      ${pkgs.gnutar}/bin/tar -xv --skip-old-files -C "$HOME" --owner=user --group=users \
        -f ${./skel.tar}
    '';

    xdg.configFile."xfce4/xfconf/xfce-perchannel-xml/xfce4-panel.xml" = {
      source = ''${./xfce4-panel.xml}'';
      force = true;
    };

    services.network-manager-applet.enable = config.talent.wifiLock == "";
    programs.firefox = {
      enable = true;
      configPath = ".mozilla/firefox";
      profiles.default = {
        id = 0;
        name = "Talentnix firefox profile";
        # This will delete all previous bookmarks. Unfortunate.
        bookmarks.force = true;
        bookmarks.settings = [{
          toolbar = true;
          bookmarks = [
            {
              name = "Obozowe SIO2";
              url = obozUrl;
            }
            {
              name = "Wyzwania";
              url = wyzwUrl;
            }
          ];
        }];
        search = {
          default = "ddg";
          force = true;
        };
        # TODO:
        # - Don't show "Import bookmarks" in the bookmark bar.
        # - Empty the initial shortcuts like youtube and wikipedia.
        settings = {
          # Disable the "Import bookmarks" and onboarding tour.
          "browser.aboutwelcome.enabled" = false;
          "browser.messaging-system.whatsNewPanel.enabled" = false;

          # Disable the "Privacy Notice" and data collection prompts.
          "datareporting.policy.dataSubmissionEnabled" = false;
          "datareporting.healthreport.uploadEnabled" = false;
          "browser.discovery.enabled" = false;

          # Clean up the new tab page (shortcuts, pocket, etc.).
          "browser.newtabpage.activity-stream.showSponsored" = false;
          "browser.newtabpage.activity-stream.showSponsoredTopSites" = false;
          "browser.newtabpage.activity-stream.feeds.section.topstories" = false;
        };
      };
    };

    # Nowe laptopy nie beda sie gotowaly z VSC
    programs.vscodium = {
      enable = true;
      package = pkgs.vscodium.override { commandLineArgs = "--password-store=basic"; };
      profiles.default.extensions = with pkgs.vscode-extensions; [
        llvm-vs-code-extensions.vscode-clangd
        codeRunner
        cCppCompileRun
        cppDebug
      ];
      profiles.default.mutableUserSettings = true;
      profiles.default.userSettings = {
        "update.showReleaseNotes" = false;
        "extensions.autoUpdate" = false;
        "extensions.autoCheckUpdates" = false;
        "security.workspace.trust.enabled" = false;
        "terminal.integrated.commandsToSkipShell" = [ "extension.Debug" "code-runner.run" ];

        "clangd.path" = "${pkgs.clang-tools}/bin/clangd";
        "clangd.checkUpdates" = false;
        "clangd.fallbackFlags" = [ "-std=c++23" ];

        "code-runner.runInTerminal" = true;
        "code-runner.saveAllFilesBeforeRun" = true;
        "code-runner.fileDirectoryAsCwd" = true;
        "code-runner.ignoreSelection" = true;
        "code-runner.executorMap" = {
          "cpp" = "g++ -std=c++23 -Wall -Wextra -O2 -g $fileName -o $fileNameWithoutExt && ./$fileNameWithoutExt";
        };

        "c-cpp-compile-run.cpp-flags" = "-std=c++23 -Wall -Wextra -O0 -g";
        "c-cpp-compile-run.output-location" = "";
        "c-cpp-compile-run.skip-if-compiled" = false;
        "c-cpp-compile-run.debugger-path" = "${pkgs.gdb}/bin/gdb";
      };
    };

    home.activation.vscodiumDefaultSettings = lib.hm.dag.entryBetween [ "vscodiumMutableUserSettings" ] [ "linkGeneration" ] ''
      if [[ ! -e "$HOME/.config/VSCodium/User/settings.json" ]]; then
        run mkdir -p "$HOME/.config/VSCodium/User"
        run install -m 644 ${vscodiumDefaultSettings} "$HOME/.config/VSCodium/User/settings.json"
      fi
    '';

    xdg.configFile."clangd/config.yaml".text = ''
      If:
        PathMatch: .*\.c
      CompileFlags:
        Remove: [-std=c++23]
    '';

    # To nie działa do końca, bo potrza xfconf poniżej. Można zastąpić package'ami
    gtk = let
      arcDark = {
        name = "Arc-Dark";
        package = pkgs.arc-theme;
      };
    in {
      enable = true;
      iconTheme = {
        name = "Arc";
        package = pkgs.arc-icon-theme;
      };
      theme = arcDark;
      gtk4.theme = arcDark;
    };

    xfconf.settings = {
      xsettings = {
        "Net/ThemeName" = "Arc-Dark";
        "Net/IconThemeName" = "Arc";
      };
      xfce4-power-manager = {
        "xfce4-power-manager/lid-action-on-ac" = 1;
        "xfce4-power-manager/lid-action-on-battery" = 1;
        "xfce4-power-manager/logind-handle-lid-switch" = false;
        "xfce4-power-manager/lock-screen-suspend-hibernate" = false;
      };
      xfce4-screensaver = {
        "lock/enabled" = false;
      };
      xfce4-desktop = builtins.listToAttrs (
        builtins.map
          (x: {
            name = "backdrop/screen0/monitor${x}-1/workspace0/last-image";
            value = "${../assets/wallpaper.png}";
          }) [ "LVDS" "HDMI" "DP" "eDP" "Virtual" ]);
    };

    home.stateVersion = "25.05";
  };
}
