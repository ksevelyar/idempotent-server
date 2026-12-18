{config, ...}: {
  networking.firewall.allowedUDPPorts = [444];
  networking.firewall.checkReversePath = "loose";

  boot.kernel.sysctl."net.ipv4.ip_forward" = 1;
  networking.firewall.extraCommands = ''
    iptables -N skynet-forward
    iptables -A skynet-forward -i skynet -o skynet -s 10.10.10.0/24 -d 10.10.10.0/24 -j ACCEPT
    iptables -A skynet-forward -j DROP
    iptables -I FORWARD -i skynet -j skynet-forward
    iptables -I FORWARD -o skynet -j skynet-forward
  '';
  networking.firewall.extraStopCommands = ''
    iptables -D FORWARD -i skynet -j skynet-forward 2>/dev/null || true
    iptables -D FORWARD -o skynet -j skynet-forward 2>/dev/null || true
    iptables -F skynet-forward 2>/dev/null || true
    iptables -X skynet-forward 2>/dev/null || true
  '';

  age.secrets.amneziawg-cluster-0.file = ../../secrets/amneziawg/cluster-0.age;

  services.avahi = {
    enable = true;
    nssmdns4 = true;
    settings = {
      publish = {
        "disable-publishing" = false;
        "publish-workstation" = true;
      };
      reflector."enable-reflector" = true;
    };
  };

  networking.wg-quick.interfaces.skynet = {
    type = "amneziawg";
    address = ["10.10.10.1/24"];
    listenPort = 444;
    privateKeyFile = config.age.secrets.amneziawg-cluster-0.path;
    extraOptions = {
      Jc = 4;
      Jmin = 8;
      Jmax = 80;
      S1 = 41;
      S2 = 72;
      H1 = 213421;
      H2 = 425731;
      H3 = 739391;
      H4 = 923743;
    };
    peers = [
      {
        publicKey = "PmZp9vZ4OikM7ysbqbKK55a9GcSZQ86zMjfchT0s1Qw=";
        allowedIPs = ["10.10.10.2/32"];
      }
      {
        publicKey = "QJQU+b4Kj9CuM6u6Cw+wh4Smya5hyBuF46Sas57FJR8=";
        allowedIPs = ["10.10.10.3/32"];
      }
      {
        publicKey = "LJO3YRiajuDhx5r8rGAS92dgRLiffVKiKzXkHKghcF8=";
        allowedIPs = ["10.10.10.4/32"];
      }
    ];
  };
}
