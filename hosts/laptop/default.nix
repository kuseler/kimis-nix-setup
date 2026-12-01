{ config, lib, pkgs, ... }:

{
  imports = [
    ../../nixos
    ./hardware-configuration.nix
    ./packages.nix
  ];

  networking.hostName = "laptop";
  networking.useDHCP = false;
  networking.networkmanager = {
    enable = true;
    plugins = [ pkgs.networkmanager-openvpn ];
  };

  networking.firewall = {
    checkReversePath = "loose";
    trustedInterfaces = [ config.services.tailscale.interfaceName ];
    allowedUDPPorts = [ config.services.tailscale.port ];
  };

  # Match TTY (ly) keyboard layout to Niri/Sway
  console.keyMap = "de";

  # Intel integrated graphics (+ 32-bit for Wine/Proton)
  hardware.graphics = {
    enable = true;
    enable32Bit = true;
    extraPackages = with pkgs; [
      intel-media-driver
      vpl-gpu-rt
    ];
    extraPackages32 = with pkgs.pkgsi686Linux; [
      intel-media-driver
    ];
  };

  environment.sessionVariables = {
    LIBVA_DRIVER_NAME = "iHD";
    NIXOS_OZONE_WL = "1";
  };

  # Restrict ESP permissions to silence systemd-boot random-seed warning
  # without hand-editing auto-generated hardware-configuration.nix
  fileSystems."/boot".options = lib.mkForce [ "fmask=0077" "dmask=0077" ];

  # Virtual webcam (v4l2loopback)
  boot.extraModulePackages = [ config.boot.kernelPackages.v4l2loopback ];
  boot.kernelModules = [ "v4l2loopback" ];
  boot.extraModprobeConfig = ''
    options v4l2loopback exclusive_caps=1 card_label="Virtual Camera"
  '';

  # Zsh completion and prompt are managed by Home Manager + Oh My Zsh on laptop
  programs.zsh = {
    enableGlobalCompInit = false;
    promptInit = "";
    ohMyZsh.enable = false;
  };

  # Allow dynamically-linked prebuilt binaries/wheels (pipx, poetry, pnpm, rustup)
  programs.nix-ld.enable = true;

  # Required for GTK4/libadwaita color-scheme, gvfs, and portal GSettings
  programs.dconf.enable = true;

  # Wayland compositors & display manager
  services.displayManager.ly.enable = true;
  programs.niri.enable = true;
  programs.sway = {
    enable = true;
    wrapperFeatures.gtk = true;
  };

  # Bridge Sway into graphical-session.target so systemd user services (polkit agent) start under Sway
  systemd.user.targets.sway-session = {
    description = "Sway compositor session";
    documentation = [ "man:systemd.special(7)" ];
    bindsTo = [ "graphical-session.target" ];
    wants = [ "graphical-session-pre.target" ];
    after = [ "graphical-session-pre.target" ];
  };

  environment.etc."sway/config.d/sway-session.conf".text = ''
    exec dbus-update-activation-environment --systemd DISPLAY WAYLAND_DISPLAY SWAYSOCK XDG_CURRENT_DESKTOP
    exec systemctl --user import-environment DISPLAY WAYLAND_DISPLAY SWAYSOCK XDG_CURRENT_DESKTOP && systemctl --user start sway-session.target
    exec swaymsg -t subscribe '["shutdown"]' && systemctl --user stop sway-session.target
  '';

  services.gnome.gnome-keyring.enable = true;
  security.polkit.enable = true;
  security.pam.services.ly = {
    fprintAuth = false;
    enableGnomeKeyring = true;
  };
  security.pam.services.waylock.fprintAuth = false;

  xdg.portal = {
    enable = true;
    wlr.enable = true;
    extraPortals = [
      pkgs.xdg-desktop-portal-gtk
      pkgs.xdg-desktop-portal-gnome
    ];
    config = {
      common.default = [ "gtk" ];
      niri = lib.mkForce {
        default = [ "gnome" "gtk" ];
        "org.freedesktop.impl.portal.Access" = [ "gtk" ];
        "org.freedesktop.impl.portal.Notification" = [ "gtk" ];
        "org.freedesktop.impl.portal.FileChooser" = [ "gtk" ];
        "org.freedesktop.impl.portal.Settings" = [ "gtk" ];
      };
      sway = lib.mkForce {
        default = [ "gtk" ];
        "org.freedesktop.impl.portal.ScreenCast" = [ "wlr" ];
        "org.freedesktop.impl.portal.Screenshot" = [ "wlr" ];
      };
    };
  };

  # Audio (PipeWire)
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    jack.enable = true;
  };

  # Peripherals, Bluetooth, Printing, Scanning, Fingerprint, Keyboards, MTP
  hardware.bluetooth.enable = true;
  services.fprintd.enable = true;
  services.gvfs.enable = true;
  services.avahi = {
    enable = true;
    nssmdns4 = true;
    openFirewall = true;
  };
  services.printing = {
    enable = true;
    drivers = [ pkgs.hplipWithPlugin ];
  };
  hardware.sane = {
    enable = true;
    extraBackends = [ pkgs.hplipWithPlugin ];
  };
  hardware.keyboard.qmk.enable = true;
  services.udev.packages = [ pkgs.vial ];

  # Containers, VPN, Flatpak, Gaming
  virtualisation.docker.enable = true;
  services.tailscale.enable = true;
  services.flatpak.enable = true;
  programs.steam.enable = true;

  # Fonts (including CJK for zsh special characters and Iosevka for Waybar)
  fonts.packages = with pkgs; [
    noto-fonts
    noto-fonts-cjk-sans
    noto-fonts-cjk-serif
    fira-code
    powerline-fonts
    nerd-fonts.fira-code
    nerd-fonts.iosevka
    emacs-all-the-icons-fonts
    corefonts
  ];

  users.users.kimi.extraGroups = [
    "networkmanager"
    "docker"
    "video"
    "lp"
    "scanner"
  ];

  system.stateVersion = "25.11";
}
