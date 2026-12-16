{ pkgs, ... }:

{
  home.username = "kimi";
  home.homeDirectory = "/home/kimi";
  home.stateVersion = "25.05";

  programs.git = {
    enable = true;
    settings = {
      user = {
        name = "Kimi Müller";
        email = "kimi-mueller@protonmail.com";
      };
      init.defaultBranch = "master";
    };
  };

  programs.gh = {
    enable = true;
    gitCredentialHelper = {
      enable = true;
      hosts = [
        "https://github.com"
        "https://gist.github.com"
      ];
    };
  };

  programs.zsh = {
    enable = true;
    # Oh My Zsh initializes compinit itself; disable HM's duplicate compinit pass
    enableCompletion = false;
    oh-my-zsh = {
      enable = true;
      theme = "agnoster";
      plugins = [ "git" "sudo" "kubectl" ];
    };
    initContent = ''
      mkdcd() {
        mkdir -p "$1" && cd "$1"
      }

      karofetch() {
        local img_dir="$HOME/Pictures/karo"

        if [[ ! -d "$img_dir" ]]; then
          echo "Error: Directory '$img_dir' does not exist." >&2
          return 1
        fi

        local img
        img=$(find "$img_dir" -maxdepth 1 -type f \( -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" -o -iname "*.webp" \) | shuf -n 1)

        if [[ -z "$img" ]]; then
          echo "Error: No images found in '$img_dir'." >&2
          return 1
        fi

        fastfetch --logo "$img" --logo-width 30 --logo-height 15 --logo-type auto "$@"
      }

      path+=("$HOME/.emacs.d/bin")
      export PATH="$HOME/.local/bin:$HOME/.cargo/bin:''${KREW_ROOT:-$HOME/.krew}/bin:$PATH"

      if [[ -f "$HOME/shell-greeting/display.sh" ]]; then
        sh "$HOME/shell-greeting/display.sh"
      fi
    '';
  };

  programs.tmux = {
    enable = true;
    shell = "${pkgs.zsh}/bin/zsh";
    mouse = true;
    keyMode = "vi";
    historyLimit = 2000;
    extraConfig = ''
      bind u {
        capture-pane -J
        display-popup -w 80% -h 60% -T "Debug URL Viewer" "sh -c 'tmux show-buffer | ${pkgs.urlscan}/bin/urlscan; echo; echo Press ENTER to close...; read'"
      }
      bind -T copy-mode-vi v send-keys -X begin-selection
      bind -T copy-mode-vi y send-keys -X copy-selection-and-cancel
    '';
  };

  programs.nixvim = {
    enable = true;
    nixpkgs.source = pkgs.path;
    nixpkgs.config.allowUnfree = true;
    globals.mapleader = " ";

    opts = {
      number = true;
      relativenumber = true;
    };

    colorschemes.kanagawa = {
      enable = true;
      settings.theme = "lotus";
    };

    plugins = {
      treesitter = {
        enable = true;
        settings = {
          highlight.enable = true;
          indent.enable = true;
        };
      };

      lsp = {
        enable = true;
        servers = {
          rust_analyzer = {
            enable = true;
            installCargo = false;
            installRustc = false;
          };
          gopls.enable = true;
          codebook.enable = true;
        };
      };

      mini-pairs.enable = true;

      copilot-lua = {
        enable = true;
        settings = {
          suggestion.enabled = false;
          panel.enabled = false;
        };
      };

      blink-cmp-copilot.enable = true;

      blink-cmp = {
        enable = true;
        settings = {
          sources = {
            default = [ "lsp" "path" "snippets" "buffer" "copilot" ];
            providers = {
              copilot = {
                name = "copilot";
                module = "blink-cmp-copilot";
                score_offset = 100;
                async = true;
              };
            };
          };
        };
      };

      neo-tree.enable = true;
      web-devicons.enable = true;
    };

    keymaps = [
      {
        mode = "n";
        key = "<leader>e";
        action = "<cmd>Neotree toggle<cr>";
        options.desc = "Toggle file explorer";
      }
    ];
  };

  programs.k9s = {
    enable = true;
    aliases = {
      dp = "deployments";
      sec = "v1/secrets";
      jo = "jobs";
      cr = "clusterroles";
      crb = "clusterrolebindings";
      ro = "roles";
      rb = "rolebindings";
      np = "networkpolicies";
    };
    settings = {
      k9s = {
        refreshRate = 2;
        apiServerTimeout = "2m0s";
        maxConnRetry = 5;
        ui = {
          enableMouse = false;
          headless = false;
          logoless = false;
          crumbsless = false;
          splashless = false;
          reactive = false;
        };
      };
    };
  };

  xdg.configFile."codebook/codebook.toml".text = ''
    dictionaries = ["en_us", "de"]
  '';

  home.file.".prettierrc".text = builtins.toJSON {
    printWidth = 80;
    tabWidth = 2;
    useTabs = false;
    semi = true;
    singleQuote = true;
    quoteProps = "as-needed";
    jsxSingleQuote = false;
    trailingComma = "all";
    bracketSpacing = true;
    bracketSameLine = true;
    arrowParens = "avoid";
    endOfLine = "auto";
  };
}
