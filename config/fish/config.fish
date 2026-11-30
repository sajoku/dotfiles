# Silence the welcome message
set -g fish_greeting

# PATH for every shell. Homebrew first so it takes priority.
# --global keeps this file the single source of truth instead of the
# machine-local universal fish_user_paths; fish_add_path skips duplicates.
fish_add_path --global \
    /opt/homebrew/bin \
    /opt/homebrew/sbin \
    /opt/homebrew/opt/openssl@3/bin \
    /opt/homebrew/opt/libpq/bin \
    $HOME/dotfiles/bin \
    $HOME/.bin \
    $HOME/.local/bin \
    $HOME/.cargo/bin \
    $HOME/go/bin \
    $HOME/.bun/bin \
    $HOME/.config/yarn/global/node_modules/.bin \
    /Applications/Ghostty.app/Contents/MacOS

# mise: full hook for interactive shells, shims for scripts and editors
if command -q mise
    if status is-interactive
        mise activate fish | source
    else
        mise activate fish --shims | source
    end

    if command -q aube
        aube activate fish | source
        set -gx PATH $AUBE_SHIM_DIR (string match -v -- $AUBE_SHIM_DIR $PATH)
    end

    # Keep rustup's cargo ahead of anything mise puts on PATH
    set -gx PATH $HOME/.cargo/bin (string match -v -- $HOME/.cargo/bin $PATH)
end

if status is-interactive
    set -gx DEFAULT_USER "sajoku"
    set -gx LC_ALL "en_US.UTF-8"
    set -gx LANG "en_US.UTF-8"
    set -gx VISUAL nvim
    set -gx EDITOR $VISUAL
    set -gx BUNDLER_EDITOR nvim
    set -gx FZF_DEFAULT_COMMAND 'rg --files --no-ignore --hidden --follow -g "!{.git,node_modules,vendor/bundle,.venv,.tox,coverage,tmp,.yarn,}/*" -g "!{.DS_Store,.keep}" 2> /dev/null'
    set -gx FZF_CTRL_T_COMMAND "$FZF_DEFAULT_COMMAND"
    set -gx SSH_AUTH_SOCK $HOME/.1password/agent.sock

    if test -f $HOME/.config/fish/aliases.fish
        source $HOME/.config/fish/aliases.fish
    end

    # command -q pyenv; and pyenv init - | source

    set -g pierre_gamut p3
    set -g pierre_dark dark
    set -g pierre_light light
    # Not part of this repo; skip quietly on machines without it
    if test -f ~/dotfiles/pierre/starship/pierre.fish
        source ~/dotfiles/pierre/starship/pierre.fish
    end

    if command -q starship
        function starship_transient_prompt_func
            starship module character
        end
        starship init fish | source
        enable_transience
    end

    command -q zoxide; and zoxide init fish | source

    if status is-login
        tmux_chooser
    end
end
