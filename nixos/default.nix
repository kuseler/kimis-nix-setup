{ lib, pkgs, inputs, ... }:

{
  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  # Registry pinning: ensure 'nix shell nixpkgs#package' uses the same version as the system
  nix.registry.nixpkgs.flake = inputs.nixpkgs;

  # Localization & timezone defaults (override per-host if needed)
  time.timeZone = lib.mkDefault "Europe/Berlin";
  i18n.defaultLocale = lib.mkDefault "en_US.UTF-8";

  # Bootloader & kernel
  boot.loader.systemd-boot = {
    enable = true;
    configurationLimit = lib.mkDefault 10;
  };
  boot.loader.efi.canTouchEfiVariables = true;
  boot.kernelPackages = lib.mkDefault pkgs.linuxPackages;
  hardware.enableRedistributableFirmware = true;

  # Restrict ESP permissions to silence systemd-boot random-seed warning
  # without hand-editing auto-generated hardware-configuration.nix
  fileSystems."/boot".options = lib.mkForce [ "fmask=0077" "dmask=0077" ];

  # Shell (laptop disables system ohMyZsh and uses Home Manager's oh-my-zsh instead)
  programs.zsh.enable = true;
  users.defaultUserShell = pkgs.zsh;

  programs.zsh.ohMyZsh = {
    enable = lib.mkDefault true;
    theme = "agnoster";
    plugins = [ "git" "sudo" "kubectl" ];
  };

  # User account
  users.users.kimi = {
    isNormalUser = true;
    extraGroups = [ "wheel" ];
    home = "/home/kimi";
    useDefaultShell = true;
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIEzIJI/y8Qwdf150SAkZJwbOib7SjrI+h4DEdo10Utl9"
      "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAACAQCwjxE/bHVO6ytRz5zstXqIbrDiH2u04AwbEsB/L2nb+2y2jKNdSrGH13GGxrD5HkgElh9v9r3vfAx2pN0DwFBNt4dvtnlmRleovsBWvgxxYHN4V6aaQEof/GaHpxuo2cU/Mykqxl2frsvX0xzW64tMAs5mgmgU0StoaWU6dQaJiWc9sVwfuiQJMdA/nV9fCQc2VpV1Z/JcrSBjOGQ8ex7l7q7i7HmSoXGEiPwvxSpk6u5W95VeH6E4OJkxUR+FiwAncwLNcCSBqEdgEWYMtnxPFizF5yF0P0fT1kcsOBtLczmZT0siIldiQ+nrk33T+60t/LZuzU7pJgmydJDKkp+83FiHy2tw2WubCF0rNus79T6DXBHyu/TdGK0GrAL0wx5cyY/MKTCGnEtsZ2eP1XzQNc9aL03DbmRI80UlYaI9NK0rhE9rlb1tIb2GGNh2MV2zXoglw41Rt4l0XVlanoI+256qqhHDxGlb5Q+0VfKk/t6USFE2L6OwXacSZMAdM3k4IzA9HCKjy/jg6cLEAl+Z2685LwapgHXnnWM3qLb0zfmNm0nJn5qs/qaPUKAQWU13ypgGOPYwqcWfN/7KZ7p0Hfx6CY/mkCyjI8vsnq8HJ8EIjLEhTUPn2OnjbotloFy4BROEN6rfpC5fBlFuLX9NRvH9qQzBYy/98HtG6nEdEw== kimi@kimiarch"
    ];
  };

  nixpkgs.config.allowUnfree = true;

  environment.systemPackages = with pkgs; [
    github-copilot-cli
    antigravity-cli
    fastfetch
    btop
    curl
    bind.dnsutils
    iperf3
    neovim
    git
    jq
    ripgrep
    fd
    unzip
    zip
    tree
    wget
    rustc
    cargo
    rustfmt
    clippy
    k9s
    k3s
    kubectl
    fluxcd
    (wrapHelm kubernetes-helm {
      plugins = with pkgs.kubernetes-helmPlugins; [
        helm-secrets
        helm-diff
        helm-s3
        helm-git
      ];
    })
  ];

  services.k3s = {
    enable = lib.mkDefault true;
    role = lib.mkDefault "server";
    extraFlags = [
      "--write-kubeconfig-mode=644"
    ];
  };

  services.openssh.enable = lib.mkDefault true;
}
