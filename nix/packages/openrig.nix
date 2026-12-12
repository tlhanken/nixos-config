{ pkgs, lib ? pkgs.lib, ... }:
pkgs.buildNpmPackage rec {
  pname = "openrig";
  version = "0.7.31";

  src = pkgs.fetchurl {
    url = "https://registry.npmjs.org/@openrig/cli/-/cli-${version}.tgz";
    hash = "sha256-lL0g+GnUWJHmGsqmYuxzz1a3S8PDMRrG72ElXNRgGuU=";
  };

  postPatch = ''
    cp ${./openrig-package-lock.json} package-lock.json
  '';

  npmDepsHash = "sha256-MdJox5tOXzjUlRtOvcnZC0WzWHJ+GdjtQhqKSWO09Mo=";

  npmFlags = [ "--legacy-peer-deps" ];

  dontNpmBuild = true;

  nativeBuildInputs = [ pkgs.makeWrapper ];

  postInstall = ''
    wrapProgram $out/bin/rig \
      --prefix PATH : ${lib.makeBinPath [ pkgs.procps pkgs.lsof pkgs.tmux pkgs.git pkgs.openssh ]}
    wrapProgram $out/bin/openrig-tui \
      --prefix PATH : ${lib.makeBinPath [ pkgs.procps pkgs.lsof pkgs.tmux pkgs.git pkgs.openssh ]}
  '';

  meta = with lib; {
    description = "Multi-agent coordination harness and control plane for AI coding agents";
    homepage = "https://openrig.dev";
    license = licenses.asl20;
    mainProgram = "rig";
    platforms = platforms.linux;
  };
}
