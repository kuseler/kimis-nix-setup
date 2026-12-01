{ lib, pkgs, ... }:

{
  imports = [
    ../../nixos
    ./hardware-configuration.nix
  ];

  networking.hostName = "homelab";

  services.comin = {
    enable = true;
    remotes = [
      {
        name = "origin";
        url = "https://github.com/kuseler/kimis-nix-setup.git";
        branches.main.name = "master";
      }
    ];
  };

  boot.initrd.kernelModules = [ "amdgpu" ];

  # Restrict ESP permissions to silence systemd-boot random-seed warning
  # without hand-editing auto-generated hardware-configuration.nix
  fileSystems."/boot".options = lib.mkForce [ "fmask=0077" "dmask=0077" ];

  fileSystems."/export/nas" = {
    device = "/mnt/nas";
    fsType = "none";
    options = [ "bind" "nofail" ];
  };

  services.nfs.server = {
    enable = true;
    exports = ''
      /export/nas nas.fritz.box(rw,fsid=0,no_subtree_check)
    '';
  };

  services.k3s = {
    enable = true;
    role = "server"; # Use "agent" if this is a worker node joining a cluster
    # Makes the kubeconfig readable so you don't always need sudo for kubectl
    extraFlags = [
      "--write-kubeconfig-mode=644"
      "--tls-san=homelab.fritz.box"
      "--cluster-cidr=10.42.0.0/16,fd00:42::/56"
      "--service-cidr=10.43.0.0/16,fd00:43::/112"
      "--node-ip=192.168.1.80,fd3d:1e0e:3e6a:0:b25c:daff:fe2a:3de2"
      "--flannel-ipv6-masq=true"
    ];
  };

  networking.firewall = {
    trustedInterfaces = [ "cni0" "flannel.1" ];
    allowedTCPPorts = [
      2049  # NFSv4
      6443  # K3s API server
      10250 # Kubelet / metrics-server
    ];
    allowedUDPPorts = [
      8472 # Flannel VXLAN
    ];
  };

  environment.systemPackages = with pkgs; [
    k3s
    kubectl
    nfs-utils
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

  # Never change on an existing installation
  system.stateVersion = "25.05";
}
