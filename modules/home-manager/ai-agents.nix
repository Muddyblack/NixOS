{
  config,
  lib,
  pkgs,
  ...
}: let
  catalogue = {
    inherit
      (pkgs.unstable)
      aider-chat
      amp-cli
      claude-code
      codex
      crush
      cursor-cli
      github-copilot-cli
      goose-cli
      grok-build
      kiro-cli
      pi-coding-agent
      qwen-code
      ;
    inherit
      (pkgs)
      auggie
      cline
      droid
      google-antigravity-cli
      grok-bot
      junie
      kimi-code
      mimo-code
      mistral-vibe
      muse
      opencode
      openhands-cli
      ;
  };
in {
  options.ai.agents = lib.mkOption {
    type = lib.types.listOf (lib.types.enum (lib.attrNames catalogue));
    default = [];
    description = "AI coding agent CLIs to install, by catalogue name";
  };

  config.home.packages = map (name: catalogue.${name}) config.ai.agents;

  # Second Claude Code account (`claudeb` / `cc2`, CLAUDE_CONFIG_DIR=~/.claudeb).
  # It keeps its own login (.credentials.json, .claude.json: never linked), but
  # shares everything else with ~/.claude by symlink, so history (/resume), memory,
  # skills, settings and prompt history are one pool. Projects are looped over, so
  # no project names live in this public repo. Existing real files are left alone.
  config.home.activation.shareClaudeConfig = lib.hm.dag.entryAfter ["writeBoundary"] ''
    a="$HOME/.claude"
    b="$HOME/.claudeb"
    mkdir -p "$a/projects" "$b/projects"
    link() { # name: link $b/name -> $a/name unless something real is there
      if [ -e "$a/$1" ] && [ ! -e "$b/$1" ] && [ ! -L "$b/$1" ]; then
        ln -s "$a/$1" "$b/$1"
      fi
    }
    for n in skills agents commands plugins plans file-history settings.json CLAUDE.md history.jsonl; do
      link "$n"
    done
    for d in "$a"/projects/*/; do
      [ -d "$d" ] && link "projects/$(basename "$d")"
    done
  '';
}
