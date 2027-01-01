{
  config,
  lib,
  pkgs,
  ...
}: let
  # copyq = "${pkgs.copyq}/bin/copyq";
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
      ".zen"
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
  # home.packages = [pkgs.copyq];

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

  # systemd.user.services.copyq = {
  #   Unit = {
  #     Description = "CopyQ clipboard manager";
  #     After = ["graphical-session.target"];
  #     PartOf = ["graphical-session.target"];
  #   };
  #   Service =
  #     isolated
  #     // {
  #       ExecCondition = "${pkgs.runtimeShell} -c '[[ \"$XDG_CURRENT_DESKTOP\" != *GNOME* ]]'";
  #       Type = "forking";
  #       ExecStart = "${copyq} --start-server hide";
  #       # Stored options, so they can only be set once the server is up.
  #       ExecStartPost = "-${pkgs.runtimeShell} -c 'sleep 2; ${copyq} config hide_main_window true disable_tray true maxitems 50'";
  #       ReadWritePaths = ["%t" "/tmp" "-%h/.local/share/copyq" "-%h/.local/state/copyq" "-%h/.config/copyq"];
  #       Restart = "on-failure";
  #       RestartSec = 5;
  #     };
  #   Install.WantedBy = ["graphical-session.target"];
  # };

  xdg.desktopEntries = {
    clipboard-history = {
      name = "Clipboard History";
      exec = "${config.programs.vicinae.package}/bin/vicinae deeplink vicinae://launch/clipboard/history";
      icon = "edit-paste";
      categories = ["Utility"];
      noDisplay = true;
    };
    # clipboard-history-copyq = {
    #   name = "Clipboard History (CopyQ)";
    #   exec = "${copyq} toggle";
    #   icon = "copyq";
    #   categories = ["Utility"];
    #   noDisplay = true;
    # };
    vicinae-toggle = {
      name = "Toggle Vicinae";
      exec = "${config.programs.vicinae.package}/bin/vicinae toggle";
      icon = "vicinae";
      categories = ["Utility"];
      noDisplay = true;
    };
  };
}
