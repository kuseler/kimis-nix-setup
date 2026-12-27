{ pkgs, ... }:

{
  imports = [
    ../../nixos
    ./hardware-configuration.nix
    ./haos.nix
  ];

  networking.hostName = "homelab";
  networking.useDHCP = false;
  networking.bridges.br0.interfaces = [ "eno1" ];
  networking.interfaces.br0 = {
    useDHCP = true;
    macAddress = "b0:5c:da:2a:3d:e2";
  };

  # Homelab hosts the LAN DNS server inside k3s; keep external fallback
  # resolvers and ignore DHCP DNS so k3s upgrades and HAOS init don't
  # deadlock waiting on k3s DNS.
  networking.nameservers = [ "192.168.1.1" "1.1.1.1" "9.9.9.9" ];
  networking.dhcpcd.extraConfig = ''
    nohook resolv.conf
  '';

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

  services.k3s.extraFlags = [
    "--tls-san=homelab.fritz.box"
    "--cluster-cidr=10.42.0.0/16,fd00:42::/56"
    "--service-cidr=10.43.0.0/16,fd00:43::/112"
    "--node-ip=192.168.1.80,fd3d:1e0e:3e6a:0:b25c:daff:fe2a:3de2"
    "--flannel-ipv6-masq=true"
  ];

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
    nfs-utils
  ];

  system.stateVersion = "25.05";
}
