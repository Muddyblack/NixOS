{...}: {
  programs.zsh.shellAliases = {
    ll = "ls -l";
    nix-check = "nix flake update --dry-run";
    ".." = "cd ..";
    "..." = "cd ../..";
    "...." = "cd ../../..";
    "....." = "cd ../../../..";
    cls = "clear";
    copy = "cp";
    grep = "rg";
    find = "fd";
    ping = "gping";
    curl = "xh";
    lg = "lazygit";
    dysk = "dysk -a -f 'mp==/ | disk=SSD | disk=HDD | disk=remov | mp=/run/media'";
    top = "btop";
    du = "dust";
    ps = "procs --tree";
    h = "history 1 -1";
    # atuin owns history search now (Ctrl+R interactive, `hs <term>` one-shot)
    hs = "atuin search";
    hstats = "atuin stats";
    vim = "nvim";
    vi = "nvim";
    clock = "clock-rs -c blue"; # was: tty-clock -scC 4
    blender-vm = "LIBGL_ALWAYS_SOFTWARE=1 blender";
    py = "python";
    rebuild = "upnix";
    gen = "nh os list";
    clean = "nh clean all --no-direnv";
    secrets = "SOPS_AGE_KEY_FILE=$HOME/.config/sops/age/keys.txt sops";
    oc = "opencode";
    # Second Claude Code account: own login in ~/.claudeb, history/memory/skills
    # shared with ~/.claude (see ai-agents.nix).
    claudeb = "CLAUDE_CONFIG_DIR=$HOME/.claudeb claude";
    cc2 = "CLAUDE_CONFIG_DIR=$HOME/.claudeb claude";
    # Phone on the PC: virtual 1080p display, real kbd/mouse (MOD+f toggles fullscreen)
    droid = "scrcpy --keyboard=uhid --mouse=uhid --new-display=1920x1080/280 -b 20M --max-fps=60 -f";

    gs = "git status";
    ga = "git add";
    gc = "git commit";
    gp = "git push";
    gpl = "git pull";
    gst = "git stash";
    gstp = "git stash pop";
    gb = "git branch";
    gco = "git checkout";
    gd = "git diff";
    gl = "git log --oneline --graph --decorate";

    dig = "doggo";
    jq = "jaq";
    z = "__zoxide_z";
  };
}
