{
  config,
  lib,
  pkgs,
  ...
}: let
  # The clipboard daemon gets no network and can only write its own state.
  # Not a hard sandbox: it still reaches the session bus.
  isolated = {
    PrivateNetwork = true;
    NoNewPrivileges = true;
    ProtectSystem = "strict";
    ProtectHome = "read-only";
    UMask = "0077";
    InaccessiblePaths = map (path: "-%h/${path}") [
      ".ssh"
      ".gnupg"
      ".aws"
      ".config/gh"
      ".config/sops"
      ".config/keepassxc"
      ".config/google-chrome"
      ".local/share/keyrings"
      ".local/share/kwalletd"
      ".zen"
      ".claude"
      ".claudeb"
      ".gemini"
      ".vibe"
      ".codex"
      ".opencode"
      ".copilot"
      ".junie"
      ".kiro"
      ".cursor"
      ".pi"
      ".qwen"
      ".cline"
      ".factory"
      ".augment"
      ".aider"
      ".bash_history"
      ".zsh_history"
    ];
  };

  # Apps must not inherit Vicinae's network-less sandbox, so the user manager
  # starts them instead. --scope would inherit it.
  launch = pkgs.writeShellScript "vicinae-launch" ''
    exec ${pkgs.systemd}/bin/systemd-run --user --quiet --collect --same-dir \
      --slice=app.slice --property=ExitType=cgroup \
      --setenv=XDG_ACTIVATION_TOKEN -- "$@"
  '';
in {
  # The sandbox can only bind directories that already exist.
  home.activation.clipboardStateDirs = lib.hm.dag.entryAfter ["writeBoundary"] ''
    run ${pkgs.coreutils}/bin/install -d -m 700 \
      "$HOME"/.local/{share,state}/vicinae "$HOME/.cache/vicinae"
  '';

  # Vicinae only records this once its welcome wizard is clicked through.
  xdg.stateFile."vicinae/onboarding.json" = {
    force = true;
    text = builtins.toJSON {
      version = 1;
      completedAt = "2027-01-01T00:00:00Z";
    };
  };

  programs.vicinae = {
    enable = true;
    enableFirefoxIntegration = false;
    systemd.enable = true;
    settings = {
      telemetry.system_info = false;
      updates.show_notice = false;
      favicon_service = "none";
      tray.enabled = false;
      # Each desktop binds its own keys.
      global_shortcuts.toggle = "";
      # Reads every keystroke and injects input; only needed for auto-paste.
      input_server.enabled = false;
      search_files_in_root = false;
      pop_to_root_on_close = true;
      favorites = ["clipboard:history"];
      fallbacks = [];
      providers =
        {
          applications.preferences.launchPrefix = "${launch}";
          files = {
            enabled = false;
            preferences.autoIndexing = false;
          };
          clipboard.preferences = {
            ignorePasswords = true;
            evictionThreshold = "86400";
          };
        }
        // lib.genAttrs ["ai" "browser-extension" "developer" "dictation" "raycast-compat" "screenshots" "snippets"] (_: {enabled = false;});
    };
  };

  systemd.user.services.vicinae.Service =
    isolated
    // {
      ExecStart = lib.mkForce "${lib.getExe config.programs.vicinae.package} server --no-extension-runtime";
      ReadWritePaths = ["%t" "/tmp" "-%h/.local/share/vicinae" "-%h/.local/state/vicinae" "-%h/.cache/vicinae"];
    };

  xdg.desktopEntries = {
    clipboard-history = {
      name = "Clipboard History";
      exec = "${config.programs.vicinae.package}/bin/vicinae deeplink vicinae://launch/clipboard/history";
      icon = "edit-paste";
      categories = ["Utility"];
      noDisplay = true;
    };
    vicinae-toggle = {
      name = "Toggle Vicinae";
      exec = "${config.programs.vicinae.package}/bin/vicinae toggle";
      icon = "vicinae";
      categories = ["Utility"];
      noDisplay = true;
    };
  };
}
