# TODO: Temporary bridge package until nixpkgs-unstable ships `ollama-vulkan >= 0.40.21`
# (minimum version for qwen4:35b-a3b). Once nixpkgs-unstable catches up, switch
# `nix/modules/apps/ollama.nix` back to `inputs.nixpkgs-unstable.legacyPackages.<system>.ollama-vulkan`
# and remove:
#   - nix/packages/ollama-bin.nix
#   - scripts/update-ollama.sh
#   - `update-ollama` / `uol` from justfile
#   - the update-ollama.sh call in scripts/update-apps.sh
#   - the `ollama-bin` row and note in docs/PACKAGE_LEDGER.md
{ pkgs, lib ? pkgs.lib, ... }:
pkgs.stdenv.mkDerivation rec {
  pname = "ollama-bin";
  version = "0.40.21";

  src = pkgs.fetchurl {
    url = "https://github.com/ollama/ollama/releases/download/v${version}/ollama-linux-amd64.tar.zst";
    hash = "sha256-zROPjjNDOtfVwieFnn3AT2Mz5p+xrRcp2l2XJgIGTXs=";
  };

  nativeBuildInputs = [
    pkgs.zstd
    pkgs.autoPatchelfHook
    pkgs.makeBinaryWrapper
  ];

  buildInputs = [
    pkgs.stdenv.cc.cc.lib
    pkgs.vulkan-loader
    pkgs.zlib
  ];

  dontConfigure = true;
  dontBuild = true;

  unpackPhase = ''
    runHook preUnpack
    tar --zstd -xf "$src"
    runHook postUnpack
  '';

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/bin" "$out/lib/ollama"
    cp -a bin/ollama "$out/bin/ollama"
    cp -a lib/ollama/* "$out/lib/ollama/"
    # Strip NVIDIA CUDA backends (~1.5 GB); host runs AMD Radeon 780M via Vulkan.
    rm -rf "$out/lib/ollama"/cuda_*
    runHook postInstall
  '';

  postFixup = ''
    wrapProgram "$out/bin/ollama" \
      --suffix LD_LIBRARY_PATH : "${pkgs.addDriverRunpath.driverLink}/lib:${lib.makeLibraryPath [ pkgs.vulkan-loader ]}" \
      --set-default OLLAMA_VULKAN "1"
  '';

  meta = with lib; {
    description = "Get up and running with large language models locally (upstream prebuilt binary with Vulkan)";
    homepage = "https://ollama.com";
    license = licenses.mit;
    mainProgram = "ollama";
    platforms = [ "x86_64-linux" ];
  };
}
