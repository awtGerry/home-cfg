# Todos los perfiles comparten esta configuracion

# Home manager configuracion base:
_:
{
  pkgs,
  config,
  lib,
  inputs,
  ...
}:
let
  cfg = config.profiles.base;
  isDark = config.theme.variant == "dark";
  isEinkLight = config.theme.isEink && config.theme.variant == "light";

  # Workaround for SIGSEGV in Qt 6.12 QQmlVMEResolvedList triggered by Kirigami
  # PrivateActionToolButton.qml passing a live QQmlListProperty into incubateObject.
  kirigamiPatched = pkgs.kdePackages.kirigami.unwrapped.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [
      ./easyeffects/kirigami-private-action-tool-button-menu-lifetime.patch
    ];
  });
  easyeffectsPatched =
    (pkgs.replaceDirectDependencies {
      drv = pkgs.easyeffects;
      replacements = [
        {
          oldDependency = pkgs.kdePackages.kirigami.unwrapped;
          newDependency = kirigamiPatched;
        }
      ];
    })
    // {
      inherit (pkgs.easyeffects) pname version meta;
    };
in
{
  options.profiles.base = {
    enable = lib.mkEnableOption "Perfil base, siempre activo";
  };

  config = lib.mkIf cfg.enable {
    # Configuracion de GTK
    gtk = {
      enable = true;

      theme.package = pkgs.colloid-gtk-theme;
      theme.name = "Colloid";
      # theme.name = if isDark then "Colloid" else "Arc";

      cursorTheme.name = if isDark then "Posy_Cursor_Black" else "Posy_Cursor";
      cursorTheme.package = pkgs.posy-cursors;
      cursorTheme.size = 16;

      iconTheme.package = pkgs.kora-icon-theme;
      iconTheme.name = "kora";

      font = {
        name = "SF Pro Display 11";
        package = inputs.self.packages.${pkgs.stdenv.hostPlatform.system}.sf-pro;
      };

      # Probando otras fuentes...
      # font = {
      #   name = "Libertinus Sans 11";
      #   inputs.self.packages.${pkgs.system}.sf-pro;
      # };

      gtk3 = {
        bookmarks = [
          "file://${config.home.homeDirectory}/Documents"
          "file://${config.home.homeDirectory}/Downloads"
          "file://${config.home.homeDirectory}/Music"
          "file://${config.home.homeDirectory}/Pictures"
          "file://${config.home.homeDirectory}/Videos"
          "file://${config.home.homeDirectory}/Dev"
        ];
        extraConfig = {
          gtk-xft-antialias = 1;
          gtk-xft-hinting = 1;
          gtk-xft-hintstyle = "hintfull";
          gtk-xft-rgba = "rgb";
          gtk-application-prefer-dark-theme = if isDark then 1 else 0;
        };
      };

      # El default nuevo es null; GTK4 sigue usando el tema de GTK.
      gtk4.theme = config.gtk.theme;
      gtk4.extraConfig.gtk-application-prefer-dark-theme = if isDark then 1 else 0;
    };

    home.pointerCursor = {
      enable = true;
      package = pkgs.posy-cursors;
      name = if isDark then "Posy_Cursor_Black" else "Posy_Cursor";
      size = 21;
      gtk.enable = true;
      x11.enable = true;
    };

    xsession = {
      enable = true;
      numlock.enable = true;
      # NOTA: Activar esta opcion si se desea usar teclado español por defecto!
      # profileExtra = ''
      #   setxkbmap es
      # '';
    };

    # Configuracion basica de audio
    services.mpd = {
      enable = true;
      musicDirectory = "/media/Drive/Music";
      extraConfig = ''
        audio_output {
          type "pipewire"
          name "My PipeWire Output"
        }
      '';
      network.listenAddress = "any"; # if you want to allow non-localhost connections
    };

    xdg.mimeApps = {
      enable = true;
      associations.added = {
        "inode/directory" = [ "thunar.desktop" ];
      };
      defaultApplications = {
        "inode/directory" = [ "thunar.desktop" ];
      };
    };

    xdg.dataFile = {
      "easyeffects/output/Music & Movies.json" = {
        source = ./easyeffects/music-movies.json;
        force = true;
      };
      "easyeffects/output/Games & Basic.json" = {
        source = ./easyeffects/games-basic.json;
        force = true;
      };
    };

    programs = {
      sonora = {
        enable = true;
        settings = {
          general.provider = "youtube";
          playback.gapless = true;
          appearance.theme = "dark";
        };
      };
      bat = {
        enable = true;
        # "ansi" hereda los colores del terminal (e-ink -> grises)
        config.theme = lib.mkIf isEinkLight "ansi";
      };
      btop.enable = true;
      firefox = {
        enable = true; # Todos tienen firefox, solo los 'browsing' tienen firefox personalizado
        # El default nuevo es $XDG_CONFIG_HOME/mozilla/firefox.
        configPath = ".mozilla/firefox";
      };
      fzf.enable = true;
      helix.enable = config.apps.editor == "helix";
      kitty.enable = config.apps.terminal == "kitty";
      ghostty.enable = config.apps.terminal == "ghostty";
      awtst.enable = config.apps.terminal == "st";
      home-manager.enable = true;
      lsd.enable = true;
      ssh = {
        enable = true;
        enableDefaultConfig = false;
      };
      rmpc.enable = config.apps.music == "rmpc";

      anyrun.enable = config.apps.launcher == "anyrun";
      rofi.enable = config.apps.launcher == "rofi"; # Dejare rofi disponible por si regreso

      tmux = {
        enable = true;
        disableConfirmationPrompt = true;
        # terminal = "screen-256color";
        terminal = "xterm-256color"; # Arregla problemas con gruvbox
        clock24 = true;

        extraConfig = ''
          unbind C-b
          set -g prefix C-Space
          set -sg escape-time 0 

          # basics
          set -g status-style 'bg=${if isEinkLight then "#4a4a4a" else "#101010"} fg=${
            if isEinkLight then "#fffff8" else "#EEEEEE"
          }'
          set -g base-index 1
          set-option -g history-limit 64096
          set-option -g pane-active-border-style fg='${if isEinkLight then "#1a1a1a" else "#08D9D6"}'
          set-window-option -g window-status-current-style fg='${
            if isEinkLight then "#fffff8" else "#08D9D6"
          }'

          # vi settings
          set-window-option -g mode-keys vi
          bind -T copy-mode-vi v send-keys -X begin-selection
          bind -T copy-mode-vi y send-keys -X copy-pipe-and-cancel 'xclip -in -selection clipboard'
          bind -r ^ last-window
          bind -r k select-pane -U
          bind -r j select-pane -D
          bind -r h select-pane -L
          bind -r l select-pane -R

          # Moving window
          bind-key -n C-S-Left swap-window -t -1 \; previous-window
          bind-key -n C-S-Right swap-window -t +1 \; next-window
          # Resizing pane
          bind -r C-k resize-pane -U 5
          bind -r C-j resize-pane -D 5
          bind -r C-h resize-pane -L 5
          bind -r C-l resize-pane -R 5

          bind-key -r f run-shell "tmux neww tmux-fzf"
        '';
      };

      yazi = {
        enable = true;
        # El default nuevo es `y`.
        shellWrapperName = "yy";
      };
      zathura.enable = true;
      zsh.enable = true;
    };

    nixpkgs.allowedUnfree = [
      "posy-cursors"
      "unrar"
    ]
    ++ lib.optional (config.apps.music == "spotify") "spotify";

    # Otros programas
    home.packages =
      with pkgs;
      [
        adwaita-icon-theme # GTK3 fallback theme; without it apps abort on a missing icon
        # Documentos
        libreoffice
        texlab
        texliveFull
        slides

        # Conversion de archivos
        unrar
        unzip
        p7zip
        zip

        # Utilidades del sistema
        foliate # epub-reader
        gimp
        thunar
        dunst
        xdotool
        sxiv
        yt-dlp
        libnotify
        pulsemixer
        duf
        # neofetch
        xdotool
        easyeffectsPatched

        maim
        xclip
        # Network
        networkmanager
        curl
        nmap
        whois
        wget
      ]
      ++ lib.optional (config.apps.music == "spotify") spotify;
  };
}
