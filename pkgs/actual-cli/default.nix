{
  lib,
  stdenv,
  fetchurl,
  nodejs_22,
  makeWrapper,
}: let
  version = "26.12.0";
in stdenv.mkDerivation {
  pname = "actual-cli";
  inherit version;

  src = fetchurl {
    url = "https://registry.npmjs.org/@actual-app/cli/-/cli-${version}.tgz";
    hash = "sha256-s0Tmgs2VZfGjtL38QVHpOaAqVUOcvQ04D7AIzr8+n0E=";
  };

  sourceRoot = "package";

  nativeBuildInputs = [makeWrapper];
  buildInputs = [nodejs_22];

  installPhase = ''
    runHook preInstall
    mkdir -p $out/lib/actual-cli $out/bin
    cp -r dist $out/lib/actual-cli/
    makeWrapper ${lib.getExe nodejs_22} $out/bin/actual \
      --add-flags "$out/lib/actual-cli/dist/cli.js"
    runHook postInstall
  '';

  meta.mainProgram = "actual";
}
