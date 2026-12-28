{
  lib,
  pkgs,
  ...
}:

let
  # Catppuccin Mocha palette (https://catppuccin.com/palette)
  mocha = {
    rosewater = "#f5e0dc";
    flamingo = "#f2cdcd";
    pink = "#f5c2e7";
    mauve = "#cba6f7";
    red = "#f38ba8";
    maroon = "#eba0ac";
    peach = "#fab387";
    yellow = "#f9e2af";
    green = "#a6e3a1";
    teal = "#94e2d5";
    sky = "#89dceb";
    sapphire = "#74c7ec";
    blue = "#89b4fa";
    lavender = "#b4befe";
    text = "#cdd6f4";
    subtext1 = "#bac2de";
    subtext0 = "#a6adc8";
    overlay2 = "#9399b2";
    overlay1 = "#7f849c";
    overlay0 = "#6c7086";
    surface2 = "#585b70";
    surface1 = "#45475a";
    surface0 = "#313244";
    base = "#1e1e2e";
    mantle = "#181825";
    crust = "#11111b";
  };

  blerc = pkgs.writeText "blerc" ''
    # Keep prompt clean — Starship already renders exit status & command duration
    bleopt prompt_eol_mark=""
    bleopt exec_errexit_mark=""
    bleopt exec_elapsed_mark=""
    bleopt exec_exit_mark=""
    bleopt term_cursor_external=6
    blehook/eval-after-load keymap_emacs 'bleopt keymap_emacs_mode_string_multiline=""; ble-bind -m emacs --cursor 6'

    # Responsive inline autosuggestions & completion menu
    bleopt complete_auto_delay=50
    bleopt complete_menu_style=align-nowrap
    bleopt complete_menu_color=on
    bleopt complete_menu_filter=on
    bleopt highlight_syntax=on
    bleopt highlight_filename=on
    bleopt highlight_variable=on

    # Catppuccin Mocha syntax & autosuggestion faces
    ble-face -s auto_complete            'fg=${mocha.overlay0},italic'
    ble-face -s region                   'bg=${mocha.surface1}'
    ble-face -s region_target            'fg=${mocha.base},bg=${mocha.sky}'
    ble-face -s region_match             'fg=${mocha.base},bg=${mocha.yellow}'
    ble-face -s disabled                 'fg=${mocha.overlay0}'

    ble-face -s syntax_default           'fg=${mocha.text}'
    ble-face -s syntax_command           'fg=${mocha.green}'
    ble-face -s syntax_quoted            'fg=${mocha.yellow}'
    ble-face -s syntax_quotation         'fg=${mocha.yellow}'
    ble-face -s syntax_escape            'fg=${mocha.pink}'
    ble-face -s syntax_expr              'fg=${mocha.sapphire}'
    ble-face -s syntax_error             'fg=${mocha.red},underline'
    ble-face -s syntax_varname           'fg=${mocha.rosewater}'
    ble-face -s syntax_delimiter         'fg=${mocha.overlay2}'
    ble-face -s syntax_param_expansion   'fg=${mocha.peach}'
    ble-face -s syntax_history_expansion 'fg=${mocha.mauve}'
    ble-face -s syntax_comment           'fg=${mocha.overlay0},italic'
    ble-face -s syntax_glob              'fg=${mocha.peach},bold'
    ble-face -s syntax_brace             'fg=${mocha.lavender}'

    ble-face -s command_builtin_dot      'fg=${mocha.mauve},bold'
    ble-face -s command_builtin          'fg=${mocha.green}'
    ble-face -s command_alias            'fg=${mocha.teal}'
    ble-face -s command_function         'fg=${mocha.blue}'
    ble-face -s command_file             'fg=${mocha.green}'
    ble-face -s command_keyword          'fg=${mocha.mauve}'
    ble-face -s command_jobs             'fg=${mocha.peach}'
    ble-face -s command_directory        'fg=${mocha.blue},underline'

    ble-face -s filename_directory       'fg=${mocha.blue},underline'
    ble-face -s filename_executable      'fg=${mocha.green},underline'
    ble-face -s filename_link            'fg=${mocha.teal},underline'
    ble-face -s filename_orphan          'fg=${mocha.red},underline'
    ble-face -s filename_other           'fg=${mocha.text}'

    ble-face -s argument_option          'fg=${mocha.teal}'
    ble-face -s menu_complete_selected   'fg=${mocha.base},bg=${mocha.mauve}'
    ble-face -s menu_filter_fixed        'fg=${mocha.yellow},bold'
    ble-face -s menu_filter_input        'fg=${mocha.base},bg=${mocha.yellow}'
  '';
in
{
  environment.systemPackages = with pkgs; [
    blesh
    delta
    eza
    fd
    fzf
  ];

  environment.sessionVariables = {
    EDITOR = "nvim";
    VISUAL = "nvim";
    LESS = "-R --mouse";
    MANPAGER = "sh -c 'col -bx | bat -l man -p'";
    MANROFFOPT = "-c";

    # fzf — Catppuccin Mocha palette + fd backend
    FZF_DEFAULT_COMMAND = "fd --type f --hidden --follow --exclude .git";
    FZF_CTRL_T_COMMAND = "fd --type f --hidden --follow --exclude .git";
    FZF_ALT_C_COMMAND = "fd --type d --hidden --follow --exclude .git";
    FZF_DEFAULT_OPTS = lib.concatStringsSep " " [
      "--height=45%"
      "--layout=reverse"
      "--border=rounded"
      "--info=inline-right"
      "--prompt=' '"
      "--pointer='❯'"
      "--marker='✓'"
      "--color=bg+:${mocha.surface0},bg:${mocha.base},spinner:${mocha.rosewater},hl:${mocha.red}"
      "--color=fg:${mocha.text},header:${mocha.red},info:${mocha.mauve},pointer:${mocha.rosewater}"
      "--color=marker:${mocha.lavender},fg+:${mocha.text},prompt:${mocha.mauve},hl+:${mocha.red}"
      "--color=selected-bg:${mocha.surface1},border:${mocha.surface2}"
    ];
  };

  environment.shellAliases = {
    ls = "eza --icons=auto --group-directories-first";
    ll = "eza -la --icons=auto --group-directories-first --git --header";
    la = "eza -a --icons=auto --group-directories-first";
    lt = "eza --tree --level=2 --icons=auto --group-directories-first";
    cat = "bat --paging=never";
    grep = "grep --color=auto";
    diff = "diff --color=auto";
    ip = "ip -c";
  };

  # Bash completion, colors, history hygiene, ble.sh (autosuggestions + live highlighting), and fzf
  programs.bash = {
    completion.enable = true;
    enableLsColors = true;

    interactiveShellInit = lib.mkMerge [
      # Load ble.sh early with --noattach; skip on dumb or UART serial consoles (ttyS*)
      (lib.mkBefore ''
        if [[ $- == *i* && ''${TERM:-dumb} != dumb && $(tty 2>/dev/null) != /dev/ttyS* ]]; then
          source ${pkgs.blesh}/share/blesh/ble.sh --noattach --rcfile ${blerc}
        fi
      '')

      ''
        # Richer Bash history & navigation ergonomics
        HISTCONTROL="ignoreboth:erasedups"
        HISTSIZE=50000
        HISTFILESIZE=100000
        shopt -s histappend checkwinsize globstar autocd

        # fzf keybindings & completion (use ble.sh's native integration when active)
        if [[ -n ''${BLE_VERSION-} ]]; then
          _ble_contrib_fzf_base=${pkgs.fzf}/share/fzf
          ble-import -d integration/fzf-completion
          ble-import -d integration/fzf-key-bindings
        else
          source ${pkgs.fzf}/share/fzf/completion.bash
          source ${pkgs.fzf}/share/fzf/key-bindings.bash
        fi
      ''

      # Attach ble.sh after Starship, zoxide, aliases, and fzf hooks are initialized
      (lib.mkAfter ''
        [[ ! ''${BLE_VERSION-} ]] || ble-attach
      '')
    ];
  };

  # Starship — Clean Two-Line prompt with Catppuccin Mocha + Nerd Font icons
  programs.starship = {
    enable = true;
    settings = {
      add_newline = true;
      palette = "catppuccin_mocha";
      palettes.catppuccin_mocha = mocha;

      format = lib.concatStrings [
        "$username"
        "$hostname"
        "$directory"
        "$git_branch"
        "$git_status"
        "$nix_shell"
        "$cmd_duration"
        "$status"
        "$line_break"
        "$character"
      ];

      username = {
        show_always = false;
        style_user = "bold sapphire";
        style_root = "bold red";
        format = "[󰣀 $user]($style)[@](overlay2)";
      };

      hostname = {
        ssh_only = true;
        style = "bold teal";
        format = "[$hostname]($style) ";
      };

      directory = {
        style = "bold blue";
        read_only = " 󰌾";
        read_only_style = "red";
        truncation_length = 4;
        truncation_symbol = "…/";
        format = "[ $path]($style)[$read_only]($read_only_style) ";
      };

      git_branch = {
        symbol = " ";
        style = "bold mauve";
        format = "[$symbol$branch]($style) ";
      };

      git_status = {
        style = "peach";
        format = "([$all_status$ahead_behind]($style) )";
        conflicted = "󰞇 ";
        ahead = "⇡\${count}";
        behind = "⇣\${count}";
        diverged = "⇕⇡\${ahead_count}⇣\${behind_count}";
        untracked = "?\${count}";
        stashed = "󰏗 \${count}";
        modified = "!\${count}";
        staged = "+\${count}";
        renamed = "»\${count}";
        deleted = "✘\${count}";
      };

      nix_shell = {
        symbol = " ";
        style = "bold sky";
        format = "[$symbol$state( \\($name\\))]($style) ";
      };

      cmd_duration = {
        min_time = 2000;
        style = "yellow";
        format = "[󱎫 $duration]($style) ";
      };

      status = {
        disabled = false;
        symbol = "✘ ";
        style = "bold red";
        format = "[$symbol$status]($style) ";
      };

      character = {
        success_symbol = "[❯](bold green)";
        error_symbol = "[❯](bold red)";
      };
    };
  };

  # Smart directory jumping (z / zi)
  programs.zoxide = {
    enable = true;
    enableBashIntegration = true;
  };

  # Syntax-highlighted cat & man pages (Catppuccin Mocha built into bat 0.26+)
  programs.bat = {
    enable = true;
    settings = {
      theme = "Catppuccin Mocha";
      style = "numbers,changes,header";
    };
  };

  # Git with Catppuccin Mocha delta diffs
  programs.git = {
    enable = true;
    config = {
      core.pager = "delta";
      interactive.diffFilter = "delta --color-only";
      delta = {
        navigate = true;
        dark = true;
        line-numbers = true;
        syntax-theme = "Catppuccin Mocha";
        file-style = "${mocha.text}";
        file-decoration-style = "${mocha.surface2} ul";
        hunk-header-decoration-style = "${mocha.surface2} box";
        hunk-header-style = "file line-number syntax";
        line-numbers-left-style = "${mocha.overlay0}";
        line-numbers-right-style = "${mocha.overlay0}";
        line-numbers-minus-style = "${mocha.red}";
        line-numbers-plus-style = "${mocha.green}";
        minus-style = "syntax #3b2633";
        minus-emph-style = "syntax #583142";
        plus-style = "syntax #283830";
        plus-emph-style = "syntax #365243";
      };
      merge.conflictstyle = "zdiff3";
    };
  };
}
