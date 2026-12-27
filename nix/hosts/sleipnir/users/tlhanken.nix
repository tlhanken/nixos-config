{ inputs, lib, pkgs, ... }:
{
  imports = [
    inputs.self.homeModules.home-shared
    inputs.self.homeModules.profile-hermes
    inputs.self.homeModules.profile-art
    inputs.self.homeModules.profile-craft
    inputs.self.homeModules.profile-productivity
    inputs.self.homeModules.profile-development
    inputs.self.homeModules.user-tlhanken
  ];

  home.userIdentity = {
    name = "Trevor Hanken";
    email = "trevor.hanken@gmail.com";
  };

  # Seed Ludusavi's default backup/restore path without making config.yaml read-only
  # (the GUI writes manifest timestamps and game overrides back to config.yaml).
  home.activation.seedLudusaviConfig = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    cfgDir="$HOME/.config/ludusavi"
    cfgFile="$cfgDir/config.yaml"
    if [ ! -e "$cfgFile" ]; then
      mkdir -p "$cfgDir"
      cat > "$cfgFile" <<EOF
backup:
  path: "$HOME/Nextcloud/GameSaves"
restore:
  path: "$HOME/Nextcloud/GameSaves"
EOF
    fi
  '';

  # Daily Ludusavi save-game backup (waits until ~/Nextcloud exists).
  systemd.user.services.ludusavi-backup = {
    Unit = {
      Description = "Ludusavi Steam/game save backup to Nextcloud";
      ConditionPathIsDirectory = "%h/Nextcloud";
    };
    Service = {
      Type = "oneshot";
      ExecStart = "${pkgs.ludusavi}/bin/ludusavi backup --force --path %h/Nextcloud/GameSaves";
    };
  };

  systemd.user.timers.ludusavi-backup = {
    Unit = {
      Description = "Daily Ludusavi save-game backup";
    };
    Timer = {
      OnCalendar = "daily";
      Persistent = true;
      RandomizedDelaySec = "15m";
    };
    Install = {
      WantedBy = [ "timers.target" ];
    };
  };
}
