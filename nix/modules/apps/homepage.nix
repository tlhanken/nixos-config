{ config, pkgs, lib, ... }:
let
  net = import ../../lib/network.nix;
  port = 8082;
  hosts = [
    "localhost"
    "127.0.0.1"
    "well-of-mimir-2"
    net.hosts.well-of-mimir-2.magicDns
    net.hosts.well-of-mimir-2.ip
  ];
  allowedHosts = lib.concatStringsSep "," (
    lib.concatMap (h: [ h "${h}:${toString port}" ]) hosts
  );

  # Wrap coreutils `df` so Homepage's `systeminformation.fsSize()` reports true
  # recursive ZFS pool/dataset usage (`USED` + `AVAIL` from `zfs list`) instead of
  # `statvfs()`'s single-dataset `REFER` (which misses child datasets and snapshots).
  zfsAwareDf = pkgs.writeShellScriptBin "df" ''
    set -euo pipefail

    DF="${pkgs.coreutils}/bin/df"
    ZFS="${config.boot.zfs.package}/bin/zfs"

    case " $* " in
      *"-kPT"*|*"-lkPT"*)
        if zfs_out=$("$ZFS" list -Hp -o name,used,avail 2>/dev/null); then
          "$DF" "$@" | "${pkgs.gawk}/bin/awk" -v zfs_data="$zfs_out" '
            BEGIN {
              n = split(zfs_data, lines, "\n")
              for (i = 1; i <= n; i++) {
                if (split(lines[i], f, "\t") == 3) {
                  z_used[f[1]] = int(f[2] / 1024)
                  z_avail[f[1]] = int(f[3] / 1024)
                }
              }
            }
            NR == 1 { print; next }
            $2 == "zfs" && ($1 in z_used) {
              used = z_used[$1]
              avail = z_avail[$1]
              total = used + avail
              pct = (total > 0) ? int((used * 100 + total / 2) / total) : 0
              mount = $7
              for (j = 8; j <= NF; j++) mount = mount " " $j
              printf "%s %s %.0f %.0f %.0f %d%% %s\n", $1, $2, total, used, avail, pct, mount
              next
            }
            { print }
          '
          exit 0
        fi
        ;;
    esac

    exec "$DF" "$@"
  '';

  # Override settings.yaml directly because Nix sorts attrset keys alphabetically,
  # which otherwise flips `layout` column order to AI → Dev → Home → Media.
  # Homepage v1.7.0 reads `Object.keys(settings.layout)` in file order.
  homepageSettingsYaml = pkgs.writeText "settings.yaml" ''
    title: Home
    theme: dark
    color: slate
    headerStyle: clean
    hideVersion: true
    layout:
      "Media":
        style: column
        icon: mdi-play-box-multiple
      "Home & Personal":
        style: column
        icon: mdi-home-account
      "Dev, Tools & Reference":
        style: column
        icon: mdi-wrench
      "AI & Agents":
        style: column
        icon: mdi-robot
  '';
in
{
  services.homepage-dashboard = {
    enable = true;
    openFirewall = true;
    allowedHosts = allowedHosts;

    # NOTE: Keep in sync with `homepageSettingsYaml` above (which overrides
    # `/etc/homepage-dashboard/settings.yaml` to preserve `layout` key order).
    settings = {
      title = "Home";
      theme = "dark";
      color = "slate";
      headerStyle = "clean";
      hideVersion = true;
      layout = {
        "Media" = {
          style = "column";
          icon = "mdi-play-box-multiple";
        };
        "Home & Personal" = {
          style = "column";
          icon = "mdi-home-account";
        };
        "Dev, Tools & Reference" = {
          style = "column";
          icon = "mdi-wrench";
        };
        "AI & Agents" = {
          style = "column";
          icon = "mdi-robot";
        };
      };
    };

    widgets = [
      {
        resources = {
          cpu = true;
          memory = true;
          disk = "/";
          diskUnits = "bbytes";
          expanded = true;
        };
      }
      {
        datetime = {
          text_size = "xl";
          format = {
            dateStyle = "short";
            timeStyle = "short";
            hour12 = true;
          };
        };
      }
    ];

    services = [
      {
        "Media" = [
          {
            "Jellyfin" = {
              href = "http://${net.hosts.galar.magicDns}:8096";
              description = "Media server";
              icon = "jellyfin.png";
            };
          }
          {
            "Immich" = {
              href = "http://${net.hosts.well-of-mimir-2.magicDns}:2283";
              description = "Photo library";
              icon = "immich.png";
            };
          }
          {
            "Calibre-Web" = {
              href = "http://${net.hosts.galar.magicDns}:8083";
              description = "E-book library";
              icon = "calibre-web.png";
            };
          }
        ];
      }
      {
        "Home & Personal" = [
          {
            "Home Assistant" = {
              href = "http://${net.hosts.well-of-mimir-2.magicDns}:8123";
              description = "Home automation";
              icon = "home-assistant.png";
            };
          }
          {
            "Nextcloud" = {
              href = "https://${net.hosts.well-of-mimir-2.magicDns}";
              description = "Cloud Storage & Sync";
              icon = "nextcloud.png";
            };
          }
          {
            "Paperless-ngx" = {
              href = "http://${net.hosts.well-of-mimir-2.magicDns}:28981";
              description = "Document management & OCR";
              icon = "paperless-ngx.png";
            };
          }
          {
            "Vaultwarden" = {
              href = "https://${net.hosts.well-of-mimir-2.magicDns}:8443";
              description = "Password Manager";
              icon = "vaultwarden.png";
            };
          }
        ];
      }
      {
        "Dev, Tools & Reference" = [
          {
            "Forgejo" = {
              href = "http://${net.hosts.well-of-mimir-2.magicDns}:3000";
              description = "Git service & code hosting";
              icon = "forgejo.png";
            };
          }
          {
            "IT Tools" = {
              href = "http://${net.hosts.well-of-mimir-2.magicDns}:8400";
              description = "Developer utilities";
              icon = "it-tools.png";
            };
          }
          {
            "Wikipedia (Kiwix)" = {
              href = "http://${net.hosts.well-of-mimir-2.magicDns}:8084";
              description = "Offline English Wikipedia";
              icon = "kiwix.png";
            };
          }
          {
            "God's Eye View" = {
              href = "http://${net.hosts.well-of-mimir-2.magicDns}:4173";
              description = "Real-time 3D Earth Console";
              icon = "mdi-earth";
            };
          }
        ];
      }
      {
        "AI & Agents" = [
          {
            "Open-WebUI" = {
              href = "http://${net.hosts.well-of-mimir-2.magicDns}:8080";
              description = "LLM Chat Interface";
              icon = "open-webui.png";
            };
          }
          {
            "Hermes" = {
              href = "http://${net.hosts.well-of-mimir-2.magicDns}:8642";
              description = "Agent UI";
              icon = "mdi-robot-outline";
            };
          }
          {
            "OpenRig" = {
              href = "http://${net.hosts.well-of-mimir-2.magicDns}:3030";
              description = "Multi-Agent Coordination Daemon";
              icon = "mdi-account-group";
            };
          }
          {
            "ComfyUI" = {
              href = "http://${net.hosts.well-of-mimir-2.magicDns}:8188";
              description = "Stable Diffusion UI";
              icon = "comfyui.png";
            };
          }
        ];
      }
    ];
  };

  environment.etc."homepage-dashboard/settings.yaml".source = lib.mkForce homepageSettingsYaml;

  # Docker socket access + ZFS-aware `df` wrapper for accurate pool-wide disk stats
  systemd.services.homepage-dashboard = {
    path = lib.mkBefore [ zfsAwareDf ];
    serviceConfig = {
      SupplementaryGroups = [ "docker" ];
      BindReadOnlyPaths = [ "/var/run/docker.sock:/var/run/docker.sock" ];
      # OpenZFS requires O_RDWR on /dev/zfs even for read-only `zfs list` ioctls;
      # mutating ioctls remain blocked in kernel space (DynamicUser + empty CapabilityBoundingSet).
      # PrivateUsers must be false so the host ZFS namespace is visible.
      PrivateUsers = lib.mkForce false;
      BindPaths = [ "/dev/zfs" ];
      DeviceAllow = [ "/dev/zfs rw" ];
    };
  };

  # Reverse proxy: http://well-of-mimir/ → homepage at localhost:8082
  services.nginx.virtualHosts."default" = {
    default = true;
    listen = [
      { addr = "0.0.0.0"; port = 80; }
    ];
    locations."/" = {
      proxyPass = "http://127.0.0.1:${toString port}";
      proxyWebsockets = true;
    };
  };
}