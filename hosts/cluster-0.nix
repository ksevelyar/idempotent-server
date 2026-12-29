{
  modulesPath,
  pkgs,
  config,
  inputs,
  ...
}: {
  imports = [
    (modulesPath + "/installer/scan/not-detected.nix")
    (modulesPath + "/profiles/qemu-guest.nix")

    ../sys/tty.nix
    ../sys/aliases.nix
    ../sys/nix.nix

    ../services/journald.nix
    ../services/net/nginx.nix
    ../services/net/sshd.nix
    ../services/net/wireguard.nix
    ../services/net/murmur.nix
    ../services/net/rustdesk.nix
    ../services/net/jitsi.nix
    ../services/net/xray.nix
    ../services/databases/postgresql.nix
  ];

  documentation.enable = false;
  documentation.man.cache.enable = false;
  boot.loader.grub.configurationLimit = 3;

  age.secrets.db-habits = {
    file = ../secrets/db-habits.age;
    owner = "postgres";
  };

  age.secrets.habits-axum = {
    file = ../secrets/habits-axum.age;
  };

  age.secrets.nix-bin.file = ../secrets/nix-bin.age;

  services.nix-bin = {
    enable = true;
    listen = "127.0.0.1:4225";
    environmentFile = config.age.secrets.nix-bin.path;
  };

  services.nginx.virtualHosts."cache.rusty-cluster.net" = {
    onlySSL = true;
    enableACME = true;
    listen = [
      {
        addr = "0.0.0.0";
        port = 443;
        ssl = true;
      }
    ];
    extraConfig = "client_max_body_size 0;";
    locations."/" = {
      proxyPass = "http://127.0.0.1:4225";
      extraConfig = "proxy_request_buffering off;";
    };
  };

  services.nginx.virtualHosts.nix-bin-acme = {
    serverName = "cache.rusty-cluster.net";
    useACMEHost = "cache.rusty-cluster.net";
    listen = [
      {
        addr = "0.0.0.0";
        port = 80;
      }
    ];
    locations."/".return = "404";
  };

  boot.loader.grub = {
    # no need to set devices, disko will add all devices that have a EF02 partition to the list already
    # devices = [ ];
    efiSupport = true;
    efiInstallAsRemovable = true;
  };

  zramSwap = {
    enable = true;
    algorithm = "zstd";
  };
  programs.fish.enable = true;
  environment.systemPackages = with pkgs; [
    zellij
    neovim-unwrapped
    ripgrep
    fzf
    gitMinimal
    curl
    curlie
    bottom
    ncdu
    rsync
    zoxide
    bat
    tealdeer
    tcpdump
    xray
  ];

  users.users.ksevelyar = {
    isNormalUser = true;

    extraGroups = [
      "wheel"
    ];

    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOrgLo+NfYI06fdY1BamC5o2tNeRlw1ZuPAkyy41w0Ir ksevelyar@gmail.com"
    ];

    initialHashedPassword = "$y$j9T$H52H7Xta1XhESYb2vE07C/$diE1gF.OIIOCBo6jzKATasjiKwXKhbLCEWmJd.PBZM1";
  };

  users.users = {
    root = {
      openssh.authorizedKeys.keys = [
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOrgLo+NfYI06fdY1BamC5o2tNeRlw1ZuPAkyy41w0Ir ksevelyar@gmail.com"
      ];
    };
  };
  users.defaultUserShell = pkgs.fish;

  # sudo ip route add 10.0.0.1 dev ens3
  # sudo ip address add 212.109.193.139/32 dev ens3
  # sudo ip route add default via 10.0.0.1 dev ens3
  networking = {
    useDHCP = false;
    hostName = "cluster-0";
    interfaces = {
      ens3 = {
        useDHCP = false;
        ipv4.addresses = [
          {
            address = "212.109.193.139";
            prefixLength = 32;
          }
        ];

        ipv4.routes = [
          {
            address = "10.0.0.1";
            prefixLength = 32;
          }
        ];
      };
    };

    nameservers = ["8.8.8.8" "8.8.4.4"];
    defaultGateway = {
      address = "10.0.0.1";
      interface = "ens3";
    };
  };

  system.stateVersion = "24.05";
  documentation.nixos.enable = false;

  # apps
  services.nginx.virtualHosts."api.habits.rusty-cluster.net" = {
    forceSSL = true;
    enableACME = true;

    locations."/" = {
      proxyPass = "http://localhost:3003";
      extraConfig = ''
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;

        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection "upgrade";
        proxy_read_timeout 1d;
      '';
    };
  };

  services.nginx.virtualHosts."habits.rusty-cluster.net" = {
    forceSSL = true;
    enableACME = true;

    root = inputs.habits-vue.packages.x86_64-linux.default;

    extraConfig = ''
      location / {
        try_files $uri $uri/ /index.html;
      }
    '';
  };

  services.nginx.virtualHosts."ksevelyar.dev" = {
    forceSSL = true;
    enableACME = true;

    root = inputs.blog.packages.x86_64-linux.default;
  };

  systemd.services.habits-axum = {
    wantedBy = ["multi-user.target"];
    after = ["network.target" "postgresql.service"];
    serviceConfig = {
      ExecStart = "${inputs.habits-axum.packages.${pkgs.system}.default}/bin/habits-axum";
      DynamicUser = true;
      StateDirectory = "habits-axum";
      EnvironmentFile = config.age.secrets.habits-axum.path;
    };
  };

  disko.devices = {
    disk.disk1 = {
      device = "/dev/vda";
      type = "disk";
      content = {
        type = "gpt";
        partitions = {
          boot = {
            name = "boot";
            size = "1M";
            type = "EF02";
          };
          esp = {
            name = "ESP";
            size = "500M";
            type = "EF00";
            content = {
              type = "filesystem";
              format = "vfat";
              mountpoint = "/boot";
            };
          };
          root = {
            name = "root";
            size = "100%";
            content = {
              type = "lvm_pv";
              vg = "pool";
            };
          };
        };
      };
    };
    lvm_vg = {
      pool = {
        type = "lvm_vg";
        lvs = {
          root = {
            size = "100%FREE";
            content = {
              type = "filesystem";
              format = "ext4";
              mountpoint = "/";
              mountOptions = [
                "defaults"
              ];
            };
          };
        };
      };
    };
  };
}
