# r9700-tune: Go CLI for analyzing/patching PowerPlay tables on the AMD Radeon AI PRO R9700.
# The kernel module (kernel-specific) lives in ./module.nix.
{
  buildGoModule,
  fetchFromGitHub,
  lib,
}:
buildGoModule {
  pname = "r9700-tune";
  version = "1.0.7-unstable-2025-12-30";

  src = fetchFromGitHub {
    owner = "arczewski";
    repo = "r9700-tune";
    rev = "28cae8a7748833749f5737883f3787e6db8fa2e4";
    hash = "sha256-RBnXLX2OPRM/n6OutaO4Jp12XyCUL/Wmepccfe1RI2I=";
  };

  vendorHash = null;

  meta = {
    description = "Tools to quiet the AMD Radeon AI PRO R9700 (PowerPlay table CLI)";
    homepage = "https://github.com/arczewski/r9700-tune";
    license = lib.licenses.mit;
    platforms = ["x86_64-linux"];
    mainProgram = "r9700-tune";
  };
}
