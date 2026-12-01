{ pkgs, ... }:

{
  environment.systemPackages = with pkgs; [
    # --- Wayland / WM / Desktop ---
    # (kitty, waybar, and mako are installed/configured via Home Manager)
    waylock
    wmenu
    j4-dmenu-desktop
    wdisplays
    wev
    wtype
    brightnessctl
    playerctl
    networkmanagerapplet
    polkit_gnome
    xwayland-satellite
    grim
    slurp
    swappy
    wl-clipboard
    wl-screenrec
    pavucontrol
    pulsemixer

    # --- Editors & Terminal Tools ---
    # (tmux is installed/configured via Home Manager)
    emacs-pgtk
    yazi
    fzf
    ouch
    unrar
    fdupes
    htop
    rclone
    rsync
    urlview

    # --- Browsers & Productivity ---
    firefox
    chromium
    sioyek
    obsidian
    keepassxc
    valent
    nextcloud-client
    guvcview
    feh
    chafa
    vlc
    qbittorrent
    ncspot

    # --- Terminal Toys ---
    cowsay
    figlet
    fortune
    lolcat
    nyancat
    sl
    uwufetch

    # --- Gaming (Wine / Proton for Anno, Minecraft) ---
    lutris
    prismlauncher
    wineWow64Packages.staging
    winetricks

    # --- Dev, Cloud & Kubernetes ---
    # (gh is installed/configured via Home Manager)
    go
    nodejs
    pnpm
    rustup
    cmake
    ninja
    python3
    pipx
    poetry
    kubectl
    kubernetes-helm
    kustomize
    fluxcd
    minikube
    terraform
    terraform-plugin-docs
    docker-buildx
    qmk
    vial

    # --- Networking & Security ---
    nmap
    macchanger
    openvpn
    protonvpn-gui
    shadowsocks-rust

    # --- LaTeX & Docs ---
    (texliveMedium.withPackages (ps: [
      ps.biber
      ps.biblatex
      ps.collection-langgerman
    ]))
    pandoc

    # Note: AUR-only tools not in nixpkgs (nekoget, ceserver-git, miraclecast-git,
    # dterm-git, ms-office-online) can be added via custom derivations or Nix overlays if needed.
  ];
}
