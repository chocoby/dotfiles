{ pkgs, lib, inputs, ... }:
let
  tmux-loadavg = pkgs.tmuxPlugins.mkTmuxPlugin {
    pluginName = "loadavg";
    version = "unstable";
    src = inputs.tmux-loadavg;
    rtpFilePath = "loadavg.tmux";
  };
in
{
  home.file.".config/tmux/tmux.conf".text = ''
    # prefix: C-t
    unbind C-b
    set -g prefix C-t
    bind t send prefix

    setw -g automatic-rename off
    set -g mouse on

    set -g set-titles on
    set -g set-titles-string "#S @ #H"

    # Status bar
    set -g status-left-length 100
    set -g status-right-length 100
    set -g status-left "[#S] "
    set -g status-right "[#(whoami)@#H][#{cpu_loadavg}][%Y/%m/%d(%a)%H:%M]"
    set -g status-style fg=white,bg=black
    set -g window-status-current-style fg=black,bg=white

    # Key binding
    setw -g mode-keys vi
    set -s extended-keys always
    set -as terminal-features ',xterm-ghostty:extkeys'
    set -g allow-passthrough all

    bind r source-file ~/.config/tmux/tmux.conf
    bind : command-prompt

    bind c new-window -c "#{pane_current_path}"
    bind s split-window -vc "#{pane_current_path}"
    bind v split-window -hc "#{pane_current_path}"

    bind h select-pane -L
    bind j select-pane -D
    bind k select-pane -U
    bind l select-pane -R

    bind < resize-pane -L 1
    bind > resize-pane -R 1
    bind - resize-pane -D 1
    bind + resize-pane -U 1

    ${lib.optionalString pkgs.stdenv.hostPlatform.isLinux ''
      # Avoid strange characters and enable Windows clipboard on WSL2
      # https://github.com/microsoft/WSL/issues/5931
      if-shell "grep -qi microsoft /proc/version 2>/dev/null" {
        set -sg escape-time 1
        bind -T copy-mode-vi Enter send -X copy-pipe-and-cancel "iconv -t utf16 | clip.exe"
      }

    ''}# Plugins (managed declaratively via Nix, no TPM needed)
    run-shell ${pkgs.tmuxPlugins.sensible.rtp}
    run-shell ${pkgs.tmuxPlugins.resurrect.rtp}
    run-shell ${tmux-loadavg.rtp}

    # Shell
    set -gu default-command
    set -g default-shell "$SHELL"
  '';
}
