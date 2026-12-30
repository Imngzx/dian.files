function y
    set tmp (mktemp -t "yazi-cwd.XXXXXX")
    command yazi $argv --cwd-file="$tmp"
    if read -z cwd <"$tmp"; and [ "$cwd" != "$PWD" ]; and test -d "$cwd"
        builtin cd -- "$cwd"
    end
    rm -f -- "$tmp"
end

if status is-interactive # Commands to run in interactive sessions can go here

    # No greeting
    set fish_greeting

    # Use starship
    function starship_transient_prompt_func
        starship module character
    end
    starship init fish | source
    # enable_transience
    # GNOME Keyring SSH agent
    if test -z "$SSH_AUTH_SOCK"; and test -S "$XDG_RUNTIME_DIR/keyring/ssh"
        set -gx SSH_AUTH_SOCK "$XDG_RUNTIME_DIR/keyring/ssh"
    end

    # GPG pinentry TTY (needed for curses/tty pinentry on WSL / SSH)
    if tty -s
        set -gx GPG_TTY (tty)
    end

    # Aliases
    # must install eza here
    alias clear "printf '\033[2J\033[3J\033[1;1H'"
    alias celar "printf '\033[2J\033[3J\033[1;1H'"
    alias claer "printf '\033[2J\033[3J\033[1;1H'"
    if test "$TERM" != linux
        alias ls 'eza --icons'
    end
    if test "$TERM" = xterm-kitty
        alias ssh 'kitten ssh'
    end
    alias su 'sudo -i'
    alias ff fastfetch
    alias cls clear
    alias bt btop
    alias lzg lazygit
    # Herdr advertises xterm-256color but supports Ghostty styled underline sequences.
    function nvim
        set -lx TERM "$TERM"
        if test "$HERDR_ENV" = 1; and test "$TERM" = xterm-256color
            set TERM xterm-ghostty
        end
        command nvim $argv
    end

    alias v nvim
    alias h herdr
    alias t tmux
    alias wm 'npx worldmonitor'
    alias nvd neovide

    #path
    fish_add_path "$HOME/.local/bin/"
    fish_add_path "$HOME/.local/share/bob/nvim-bin/"
    fish_add_path "$HOME/Downloads/apps/appimages/"
    fish_add_path "$HOME/go/bin"
    fish_add_path "$HOME/.bun/bin"
    fish_add_path "/home/linuxbrew/.linuxbrew/bin"
    fish_add_path "$HOME/.local/share/sonarqube-cli/bin"

    zoxide init fish | source
end

if status is-login
    # Homebrew environment
    if test -x /home/linuxbrew/.linuxbrew/bin/brew
        eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv fish)"
    end

    # ZVM (Zig Version Manager)
    set -gx ZVM_INSTALL "$HOME/.zvm/self"
    if test -d "$ZVM_INSTALL"
        fish_add_path "$HOME/.zvm/bin"
        fish_add_path "$ZVM_INSTALL"
    end
end


# Added by Antigravity CLI installer
set -gx PATH "/home/alice/.local/bin" $PATH
