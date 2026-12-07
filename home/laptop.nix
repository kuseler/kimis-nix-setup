{ pkgs, ... }:

{
  imports = [
    ./common.nix
  ];

  programs.kitty = {
    enable = true;
    settings = {
      font_size = 17.0;

      # Cyberpunk Neon theme
      background = "#000b1e";
      foreground = "#0abdc6";
      selection_background = "none";
      selection_foreground = "none";
      cursor = "#0abdc6";

      color0 = "#000b1e";
      color8 = "#1c61c2";
      color7 = "#0abdc6";
      color15 = "#0abdc6";

      color1 = "#ff0000";
      color9 = "#ff0000";

      color2 = "#d300c4";
      color10 = "#d300c4";

      color3 = "#f57800";
      color11 = "#ff5780";

      color4 = "#133e7c";
      color12 = "#00ff00";

      color5 = "#711c91";
      color13 = "#711c91";

      color6 = "#0abdc6";
      color14 = "#0abdc6";

      active_tab_foreground = "#eeeeee";
      active_tab_background = "#000d24";
      inactive_tab_foreground = "#0abdc6";
      inactive_tab_background = "#000918";
    };
  };

  programs.waybar = {
    enable = true;
    style = builtins.readFile ./files/waybar/style.css;
    settings = {
      mainBar = {
        layer = "top";
        spacing = 0;
        height = 0;
        margin-top = 8;
        margin-right = 8;
        margin-bottom = 0;
        margin-left = 8;

        modules-left = [ "sway/workspaces" "niri/workspaces" ];
        modules-center = [ "clock" ];
        modules-right = [
          "tray"
          "cpu"
          "memory"
          "battery"
          "network"
          "pulseaudio"
        ];

        "sway/workspaces" = {
          disable-scroll = true;
          all-outputs = true;
          tooltip = false;
        };

        "niri/workspaces" = {
          all-outputs = true;
        };

        tray = {
          spacing = 10;
          tooltip = false;
        };

        clock = {
          format = "{:%I:%M %p - %a, %d %b %Y}";
          tooltip = false;
        };

        cpu = {
          format = "cpu {usage}%";
          interval = 2;
          states.critical = 90;
        };

        memory = {
          format = "mem {percentage}%";
          interval = 2;
          states.critical = 80;
        };

        battery = {
          format = "bat {capacity}%";
          interval = 5;
          states = {
            warning = 20;
            critical = 10;
          };
          tooltip = false;
        };

        network = {
          format-wifi = "wifi {bandwidthDownBits}";
          format-ethernet = "eth {bandwidthDownBits}";
          format-disconnected = "no network";
          interval = 5;
          tooltip = false;
        };

        pulseaudio = {
          scroll-step = 5;
          max-volume = 150;
          format = "vol {volume}%";
          format-bluetooth = "vol {volume}%";
          nospacing = 1;
          on-click = "pavucontrol";
          tooltip = false;
        };
      };
    };
  };

  # Wayland notification daemon
  services.mako.enable = true;

  # Non-KDE Polkit authentication agent for both Niri and Sway
  systemd.user.services.polkit-gnome-authentication-agent-1 = {
    Unit = {
      Description = "Polkit GNOME authentication agent";
      After = [ "graphical-session.target" ];
      PartOf = [ "graphical-session.target" ];
    };
    Service = {
      Type = "simple";
      ExecStart = "${pkgs.polkit_gnome}/libexec/polkit-gnome-authentication-agent-1";
      Restart = "on-failure";
      RestartSec = 1;
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };

  gtk = {
    enable = true;
    font = {
      name = "Noto Sans";
      size = 10;
    };
    gtk3.extraConfig.gtk-application-prefer-dark-theme = true;
    gtk4 = {
      theme = null;
      extraConfig.gtk-application-prefer-dark-theme = true;
    };
  };

  # Required for GTK4 / libadwaita / portal dark-mode detection
  dconf.settings."org/gnome/desktop/interface" = {
    color-scheme = "prefer-dark";
  };

  xdg.mimeApps = {
    enable = true;
    defaultApplications = {
      "text/html" = "firefox.desktop";
      "x-scheme-handler/http" = "firefox.desktop";
      "x-scheme-handler/https" = "firefox.desktop";
      "x-scheme-handler/about" = "firefox.desktop";
      "x-scheme-handler/unknown" = "firefox.desktop";
    };
  };

  xdg.userDirs = {
    enable = true;
    createDirectories = true;
    setSessionVariables = false;
  };

  xdg.configFile = {
    "niri/config.kdl".source = ./files/niri/config.kdl;
    "sway/config".source = ./files/sway/config;
    "swaylock/config".source = ./files/swaylock/config;
    "fontconfig/fonts.conf".source = ./files/fontconfig/fonts.conf;
  };

  home.file = {
    ".doom.d/init.el".source = ./files/doom.d/init.el;
    ".doom.d/config.el".source = ./files/doom.d/config.el;
    ".doom.d/packages.el".source = ./files/doom.d/packages.el;
  };
}
