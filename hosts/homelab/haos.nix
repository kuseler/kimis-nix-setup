{ pkgs, ... }:

let
  stateDir = "/var/lib/haos";
  runtimeDir = "/run/haos";
  diskImage = "${stateDir}/haos.qcow2";
  ovmfVars = "${stateDir}/OVMF_VARS.fd";
  qmpSock = "${runtimeDir}/qmp.sock";
  serialSock = "${runtimeDir}/serial.sock";

  haosInit = pkgs.writeShellApplication {
    name = "haos-init";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.curl
      pkgs.jq
      pkgs.xz
      pkgs.qemu_kvm
    ];
    text = ''
      if [ ! -f "${ovmfVars}" ]; then
        cp --no-preserve=mode "${pkgs.OVMF.fd}/FV/OVMF_VARS.fd" "${ovmfVars}"
        chmod 0640 "${ovmfVars}"
      fi

      if [ ! -f "${diskImage}" ]; then
        rm -f "${diskImage}.xz.tmp" "${diskImage}.tmp"

        url="$(
          curl -fsSL https://api.github.com/repos/home-assistant/operating-system/releases/latest \
            | jq -r '.assets[] | select(.name | test("^haos_ova-[0-9].*\\.qcow2\\.xz$")) | .browser_download_url' \
            | head -n 1
        )"

        if [ -z "$url" ]; then
          echo "Failed to resolve latest HAOS qcow2.xz download URL from GitHub releases API" >&2
          exit 1
        fi

        echo "Downloading HAOS image from $url"
        curl -fsSL "$url" -o "${diskImage}.xz.tmp"
        xz -d -c "${diskImage}.xz.tmp" > "${diskImage}.tmp"
        qemu-img resize "${diskImage}.tmp" 64G
        mv "${diskImage}.tmp" "${diskImage}"
        rm -f "${diskImage}.xz.tmp"
      fi
    '';
  };

  haosStart = pkgs.writeShellApplication {
    name = "haos-start";
    runtimeInputs = [ pkgs.qemu_kvm ];
    text = ''
      exec qemu-system-x86_64 \
        -name haos \
        -enable-kvm \
        -machine q35,accel=kvm \
        -cpu host \
        -smp 2 \
        -m 4096 \
        -drive if=pflash,format=raw,readonly=on,file=${pkgs.OVMF.fd}/FV/OVMF_CODE.fd \
        -drive if=pflash,format=raw,file=${ovmfVars} \
        -drive file=${diskImage},format=qcow2,if=virtio,discard=unmap \
        -netdev tap,id=net0,ifname=taphaos,script=no,downscript=no \
        -device virtio-net-pci,netdev=net0,mac=52:54:00:48:41:4f \
        -object rng-random,id=rng0,filename=/dev/urandom \
        -device virtio-rng-pci,rng=rng0 \
        -device virtio-balloon-pci \
        -display none \
        -vnc 127.0.0.1:0 \
        -serial unix:${serialSock},server=on,wait=off \
        -qmp unix:${qmpSock},server=on,wait=off
    '';
  };

  haosStop = pkgs.writeShellApplication {
    name = "haos-stop";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.socat
    ];
    text = ''
      if [ -S "${qmpSock}" ]; then
        {
          printf '{"execute":"qmp_capabilities"}\n{"execute":"system_powerdown"}\n'
          sleep 1
        } | socat - "UNIX-CONNECT:${qmpSock}" >/dev/null 2>&1 || true
      fi

      while [ -n "''${MAINPID:-}" ] && kill -0 "$MAINPID" 2>/dev/null; do
        sleep 1
      done
    '';
  };
in
{
  users.users.haos = {
    isSystemUser = true;
    group = "haos";
    extraGroups = [ "kvm" ];
  };
  users.groups.haos = { };

  networking.interfaces.taphaos = {
    virtual = true;
    virtualType = "tap";
    virtualOwner = "haos";
  };

  networking.bridges.br0.interfaces = [ "taphaos" ];

  # Allow L2 bridged traffic across br0 when k3s enables br_netfilter
  # without weakening homelab's INPUT firewall.
  networking.firewall.extraCommands = ''
    iptables -I FORWARD 1 -i br0 -o br0 -j ACCEPT
    ip6tables -I FORWARD 1 -i br0 -o br0 -j ACCEPT
  '';
  networking.firewall.extraStopCommands = ''
    iptables -D FORWARD -i br0 -o br0 -j ACCEPT 2>/dev/null || true
    ip6tables -D FORWARD -i br0 -o br0 -j ACCEPT 2>/dev/null || true
  '';

  systemd.services.haos = {
    description = "Home Assistant OS VM";
    wantedBy = [ "multi-user.target" ];
    after = [ "network-online.target" "br0-netdev.service" ];
    wants = [ "network-online.target" ];
    requires = [ "br0-netdev.service" ];
    serviceConfig = {
      Type = "simple";
      User = "haos";
      Group = "haos";
      SupplementaryGroups = [ "kvm" ];
      StateDirectory = "haos";
      StateDirectoryMode = "0750";
      RuntimeDirectory = "haos";
      RuntimeDirectoryMode = "0750";
      ExecStartPre = "${haosInit}/bin/haos-init";
      ExecStart = "${haosStart}/bin/haos-start";
      ExecStop = "${haosStop}/bin/haos-stop";
      TimeoutStartSec = 600;
      TimeoutStopSec = 120;
      Restart = "on-failure";
      RestartSec = 10;
    };
  };

  environment.systemPackages = [ pkgs.socat ];
}
