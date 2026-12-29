let
  ksevelyar = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOrgLo+NfYI06fdY1BamC5o2tNeRlw1ZuPAkyy41w0Ir";
  users = [ksevelyar];

  # cat /etc/ssh/ssh_host_ed25519_key.pub
  cluster-0 = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIAl7A0q+qLbbQ8rdlX2XyHQ0xM9PqOa7i26HoMw8q9BS";
  cluster-1 = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIECc9zSsIhsx09cH1Hut1+CwKyS30mB1mJZvl18cEiHY root@cluster-1";
  systems = [cluster-0 cluster-1];
in {
  "secrets/murmur.age".publicKeys = users ++ systems;
  "secrets/db-habits.age".publicKeys = users ++ systems;
  "secrets/habits-axum.age".publicKeys = users ++ systems;
  "secrets/nix-bin.age".publicKeys = [ksevelyar cluster-0];
  "secrets/amneziawg/cluster-0.age".publicKeys = [ksevelyar cluster-0];
  "secrets/cluster-1-xray.age".publicKeys = users ++ systems;
  "secrets/duckdns.age".publicKeys = [ksevelyar cluster-1];
  "secrets/root-password.age".publicKeys = users ++ systems;

  "secrets/wifi.age".publicKeys = [ksevelyar];
  "secrets/xray.age".publicKeys = [ksevelyar cluster-0];
}
