{
  lib,
  appimageTools,
  fetchurl,
}:
let
  version = "0.9.3";
in
appimageTools.wrapAppImage {
  pname = "learnharness";
  inherit version;

  src = fetchurl {
    url = "https://github.com/amosblomqvist/learnharness/releases/download/v${version}/LearnHarness-${version}-x86_64.AppImage";
    hash = "sha256-iJwRAax6dotveQITTmVx9EjIIDgmb7hH/qlxtmFfJ6I=";
  };

  exeName = "learnharness";

  meta = {
    description = "Agent harness for learning: adaptive teaching, practice, and a persistent knowledge graph";
    homepage = "https://github.com/amosblomqvist/learnharness";
    downloadPage = "https://github.com/amosblomqvist/learnharness/releases";
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    license = lib.licenses.agpl3Only;
    platforms = [ "x86_64-linux" ];
    mainProgram = "learnharness";
  };
}