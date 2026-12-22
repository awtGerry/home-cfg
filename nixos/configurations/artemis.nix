{
  self,
  config,
  lib,
  pkgs,
  ...
}:
let
  mkSurfshark = ovpn: {
    autoStart = false;
    up = "echo nameserver $nameserver | ${pkgs.openresolv}/sbin/resolvconf -m 0 -a $dev";
    down = "${pkgs.openresolv}/sbin/resolvconf -da $dev";
    config = ''
      config ${ovpn}
      auth-user-pass ${config.sops.secrets.surfshark_auth.path}
      script-security 2
    '';
  };
in
{
  nix.allowedUnfree = [
    "unrar"
    "steam"
    "steam-unwrapped"
  ];
  nix.settings.experimental-features = [
    "ca-derivations"
    "impure-derivations"
  ];
  nix.distributedBuilds = true;

  zramSwap.enable = true;
  zramSwap.memoryPercent = 20;

  services.lvm.boot.thin.enable = true;
  boot.enableContainers = false;

  # Secrets
  sops.age.sshKeyPaths = [ "/etc/ssh/ssh_host_ed25519_key" ];
  sops.defaultSopsFile = "${self}/secrets/artemis/dev.yaml";
  sops.secrets.surfshark_auth = {
    owner = "root";
    group = "root";
    mode = "0600";
  };
  # vpn
  # I should use soups for this? Commit the files are not an option...
  services.openvpn.servers = {
    surfshark-us = mkSurfshark "${self}/surfshark/us-hou.prod.surfshark.comsurfshark_openvpn_tcp.ovpn";
    surfshark-mx = mkSurfshark "${self}/surfshark/mx-qro.prod.surfshark.comsurfshark_openvpn_tcp.ovpn";
    # surfshark-us = mkSurfshark "${self}/surfshark/us-hou.prod.surfshark.com/surfshark_openvpn_tcp.ovpn";
    # surfshark-mx = mkSurfshark "${self}/surfshark/mx-qro.prod.surfshark.com/surfshark_openvpn_tcp.ovpn";
  };
  security.sudo.extraRules = [
    {
      users = [ "gerry" ];
      commands = [
        {
          command = "${pkgs.systemd}/bin/systemctl start openvpn-surfshark-us.service";
          options = [ "NOPASSWD" ];
        }
        {
          command = "${pkgs.systemd}/bin/systemctl start openvpn-surfshark-mx.service";
          options = [ "NOPASSWD" ];
        }
        {
          command = "${pkgs.systemd}/bin/systemctl stop openvpn-surfshark-us.service";
          options = [ "NOPASSWD" ];
        }
        {
          command = "${pkgs.systemd}/bin/systemctl stop openvpn-surfshark-mx.service";
          options = [ "NOPASSWD" ];
        }
      ];
    }
  ];

  # Configuracion de red
  networking = {
    hostName = "artemis";
    # networkmanager.enable = true;

    firewall = {
      enable = true;
      allowedTCPPorts = [
        3000
        8080
        1234
        443
        80
        587
        22
        9002
        9003
      ];
    };
  };

  time.timeZone = "America/Mexico_City";

  environment.systemPackages = [
    pkgs.iptables
    pkgs.sbctl
    pkgs.efibootmgr
    pkgs.tpm2-tools
    # pkgs.libsForQt5.qt5.qtgraphicaleffects
    # pkgs.libsForQt5.qt5.qtwebengine # Insecure package

    # Para virtualizacion
    # pkgs.qemu
    # pkgs.quickemu
    # pkgs.quickgui
    # pkgs.libvirt
    # (pkgs.writeShellScriptBin "qemu-system-x86_64-uefi" ''
    #   qemu-system-x86_64 \
    #     -bios ${pkgs.OVMF.fd}/FV/OVMF.fd \
    #     "$@"
    # '')
  ];

  # Xserver
  services.xserver = {
    enable = true;
    xkb.layout = "us";
    videoDrivers = [ "amdgpu" ]; # @necesary
  };

  # Utiliza `Bloq Mayus.` como `ESC`
  services.interception-tools = {
    enable = true;
    plugins = [ pkgs.interception-tools-plugins.caps2esc ];
    udevmonConfig = ''
      - JOB: "${pkgs.interception-tools}/bin/intercept -g $DEVNODE | ${pkgs.interception-tools-plugins.caps2esc}/bin/caps2esc -m 1 | ${pkgs.interception-tools}/bin/uinput -d $DEVNODE"
        DEVICE:
          EVENTS:
            EV_KEY: [KEY_CAPSLOCK, KEY_ESC]
    '';
  };

  services.displayManager = {
    sddm = {
      enable = true;
      wayland.enable = true;
      theme = "${import ../../home/modules/programs/sddm/default.nix { inherit pkgs; }}";
    };
    sessionPackages = [ pkgs.hyprland ];
  };

  services.dbus.packages = [ pkgs.dconf ];
  services.printing.enable = true; # cups

  # Host centralizado de agentes (SSH + Tailscale + ahorro de energia).
  # TODO: agregar la llave publica de WSL antes de poder entrar por SSH.
  awt.server = {
    enable = true;
    authorizedKeys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOUunfuYDSkD6wVWMeNvPYcbJAF4xVP3tZqcqCoz3YCF gerry@freya"
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDe2ioO/juagSP5tmVksNnxXDL8XkHoc60Kb0GKdWKAc victor_rodriguez@ThinkPad-VR"
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIFd22CXlBqtBJeSpw2SlS6O8uT06B9TRiOXy14RRTG6O gerry@sol"
    ];
  };

  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    jack.enable = true;
    pulse.enable = true;

    # Arregla problemas de audio en algunos juegos
    extraConfig.pipewire."99-custom" = {
      "context.properties" = {
        "default.clock.rate" = 48000;
        "default.clock.quantum" = 256;
        "default.clock.min-quantum" = 256;
        "default.clock.max-quantum" = 2048;
      };
      "context.modules" = [
        {
          name = "libpipewire-module-rtkit";
          args = {
            "nice.level" = -15;
            "rt.prio" = 88;
            "rt.time.soft" = 200000;
            "rt.time.hard" = 200000;
          };
          flags = [
            "ifexists"
            "nofail"
          ];
        }
      ];
    };

  };

  # TODO: I'll handle this with home-manager
  # services.mpd = {
  #   enable = true;
  #   musicDirectory = "/media/Drive/Music";
  #   extraConfig = ''
  #     audio_output {
  #       type "pipewire"
  #       name "My PipeWire Output"
  #     }
  #   '';

  #   # network.listenAddress = "any"; # if you want to allow non-localhost connections
  # };

  services.libinput = {
    enable = true;
    mouse.accelProfile = "flat";
  };

  hardware.bluetooth.enable = true;

  hardware.graphics = {
    enable = true;
    enable32Bit = true;
  };
  # hardware.graphics.extraPackages = with pkgs; [ rocmPackages.clr.icd ]; # No funciona para 5000 cards.

  virtualisation = {
    # BUG: waydroid seems broken in NixOS (or may not, but I have no time to check)
    # waydroid.enable = true; # Emulador android para wayland
    docker = {
      enable = true;
      daemon.settings = {
        data-root = "/media/Drive/docker";
      };
    };
    containers.enable = true;
    # libvirtd = {
    #   enable = true;
    #   qemu = {
    #     swtpm.enable = true;
    #   };
    # };
    spiceUSBRedirection.enable = true;
  };

  # data-root is on the shared drive (nofail); wait for the mount before dockerd.
  systemd.services.docker = {
    unitConfig.RequiresMountsFor = [ "/media/Drive" ];
  };

  services.spice-vdagentd.enable = true;

  users.groups.libvirtd.members = [ "gerry" ];

  users.users = {
    gerry = {
      isNormalUser = true;
      shell = pkgs.zsh;
      extraGroups = [
        "wheel"
        "docker"
        "audio"
        "networkmanager"
        "libvirtd"
        "kvm"
        "libvirt"
        "input"
      ];
    };

    gamer = {
      isNormalUser = true;
      extraGroups = [
        "audio"
        "networkmanager"
      ];
    };
  };

  # Activa algunos programas (zsh necesario)
  programs = {
    steam.enable = true;
    nix-ld.enable = true;
    nix-ld.libraries = with pkgs; [
      libX11
      libXcursor
      libXrandr
      libXrender
      libXi
      libXext
      libXtst
      vulkan-loader
      libXxf86vm
      libglvnd
      openal
      zlib
      glib
      libxkbcommon # cua-driver, el computer_use de los bots de Hermes
    ];
    # virt-manager.enable = true;

    # Arregla algunos problemas con helix y tmux
    screen = {
      enable = true;
      screenrc = ''
        maptimeout 0
      '';
    };

    zsh.enable = true;
    zsh.enableCompletion = false;
  };

  # Fuerza a usar la misma version de mesa
  environment.extraInit = lib.mkIf config.hardware.graphics.enable ''
    export LD_LIBRARY_PATH=$LD_LIBRARY_PATH''${LD_LIBRARY_PATH:+:}${
      lib.makeLibraryPath [
        config.hardware.graphics.package.out
        config.hardware.graphics.package32.out
      ]
    }
  '';

  environment = {
    variables.NIXOS_OZONE_WL = "1"; # Permite usar algunos programas que usan wayland
    sessionVariables = {
      DOTNET_ROOT = "${pkgs.dotnet-aspnetcore_9}/share/dotnet/";
      XDG_CACHE_HOME = "$HOME/.cache";
      XDG_CONFIG_HOME = "$HOME/.config";
      XDG_DATA_HOME = "$HOME/.local/share";
      XDG_STATE_HOME = "$HOME/.local/state";
      XDG_DOWNLOAD_DIR = "$HOME/Downloads";
      XDG_DOCUMENTS_DIR = "$HOME/Documents";
      XDG_MUSIC_DIR = "$HOME/Music";
      XDG_PICTURES_DIR = "$HOME/Pictures";
      XDG_VIDEOS_DIR = "$HOME/Videos";
      XDG_TEMPLATES_DIR = "$HOME/Templates";
      XDG_DESKTOP_DIR = "$HOME/Desktop";
    };
  };

  # This value determines the NixOS release with which your system is to be
  # compatible, in order to avoid breaking some software such as database
  # servers. You should change this only after NixOS release notes say you
  # should.
  system.stateVersion = "23.11"; # Did you read the comment?
}
