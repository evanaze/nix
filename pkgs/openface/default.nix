{
  buildGoModule,
  lib,
  fetchFromGitHub,
}:
buildGoModule rec {
  pname = "openface";
  version = "0.5.1";

  src = fetchFromGitHub {
    owner = "openface-ai";
    repo = "openface";
    tag = "v${version}";
    hash = "sha256-LoEvyzoZ8OZaEtsSaNNOQJZI8Rck4LPr6aii42LRWJA=";
  };

  # Zero CGO dependencies; build the unified CLI (cmd/openface) and the
  # community auto-seeder daemon (cmd/openface-seeder), not openface-api.
  subPackages = [
    "cmd/openface"
    "cmd/openface-seeder"
  ];

  vendorHash = "sha256-8mAQQdUVkaIVswg8+dOJ0L4YtNVQa90DJ3+tHFVNVF4=";

  ldflags = [ "-s" "-w" ];

  meta = {
    description = "Permanent archival layer for open-source AI: pull verified models/datasets over BitTorrent v2 + WebSeeds, run local inference, seed zero-copy";
    homepage = "https://github.com/openface-ai/openface";
    changelog = "https://github.com/openface-ai/openface/blob/v0.5.1/CHANGELOG.md";
    license = lib.licenses.mit;
    mainProgram = "openface";
  };
}