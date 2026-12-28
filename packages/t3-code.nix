{
  lib,
  stdenvNoCC,
  fetchurl,
}:

let
  version = "0.1.19-nightly.20261228.6939";
  sources = {
    aarch64-linux = {
      arch = "linux-arm64";
      sha256 = "b95df7a7588e52d3dda31ddbfbabe44dc4c6510cfc8eef4f79883eaf16995ddf";
    };
  };
  source =
    sources.${stdenvNoCC.hostPlatform.system}
      or (throw "Unsupported system for t3-code: ${stdenvNoCC.hostPlatform.system}");
in
stdenvNoCC.mkDerivation {
  pname = "t3-code";
  inherit version;

  src = fetchurl {
    url = "https://github.com/pingdotgg/t3code/releases/download/v${version}/t3-${version}-${source.arch}.tar.gz";
    inherit (source) sha256;
  };

  sourceRoot = "t3-${source.arch}";

  # The `t3` binary is a Node.js Single Executable Application (.note.node.sea).
  # Stripping or running patchelf on it corrupts the embedded JS payload; rely
  # on programs.nix-ld on NixOS instead.
  dontPatchELF = true;
  dontStrip = true;
  dontFixup = true;

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/lib/t3-code" "$out/bin"
    cp -a . "$out/lib/t3-code/"
    chmod 0755 "$out/lib/t3-code/t3"
    ln -s "$out/lib/t3-code/t3" "$out/bin/t3"
    runHook postInstall
  '';

  meta = with lib; {
    description = "T3 Code headless server and CLI";
    homepage = "https://github.com/pingdotgg/t3code";
    platforms = builtins.attrNames sources;
    mainProgram = "t3";
  };
}
