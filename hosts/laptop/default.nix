{ config, lib, pkgs, ... }:

{
  imports = [
    ../../nixos
    ./hardware-configuration.nix
    ./packages.nix
  ];

  networking.hostName = "laptop";
  networking.networkmanager = {
    enable = true;
    plugins = [ pkgs.networkmanager-openvpn ];
  };

  # Match TTY (ly) keyboard layout to Niri/Sway
  console.keyMap = "de";

  # Disable server defaults inherited from nixos/default.nix
  services.comin.enable = false;
  services.openssh.enable = false;

  # Intel integrated graphics (+ 32-bit for Wine/Proton)
  hardware.graphics = {
    enable = true;
    enable32Bit = true;
    extraPackages = with pkgs; [
      intel-media-driver
      vpl-gpu-rt
    ];
  };

  # Use the default stable kernel so out-of-tree modules (v4l2loopback) stay reliable
  boot.kernelPackages = pkgs.linuxPackages;

  # Virtual webcam (v4l2loopback)
  boot.extraModulePackages = [ config.boot.kernelPackages.v4l2loopback ];
  boot.kernelModules = [ "v4l2loopback" ];

  # Zsh/Oh My Zsh is managed via Home Manager on laptop to avoid double-sourcing
  programs.zsh.ohMyZsh.enable = false;

  # Wayland compositors & display manager (no KDE, no gnome-keyring — using KeePassXC)
  services.displayManager.ly.enable = true;
  programs.niri.enable = true;
  programs.sway = {
    enable = true;
    wrapperFeatures.gtk = true;
  };
  services.gnome.gnome-keyring.enable = lib.mkForce false;
  security.polkit.enable = true;
  security.pam.services.waylock = { };
  security.pam.services.ly.fprintAuth = false;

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
        "org.freedesktop.impl.portal.FileChooser" = [ "gtk" ];
      };
      sway = lib.mkForce {
        default = [ "wlr" "gtk" ];
      };
    };
  };

  # Audio (PipeWire)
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
  services.printing = {
    enable = true;
    drivers = [ pkgs.hplip ];
  };
  hardware.sane = {
    enable = true;
    extraBackends = [ pkgs.hplip ];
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
}
