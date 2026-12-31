# r9700_tune kernel module + apply script, built against a specific kernel.
# Usage: callPackage ./module.nix {kernel = config.boot.kernelPackages.kernel;}
{
  stdenv,
  lib,
  fetchFromGitHub,
  kernel,
  bash,
  coreutils,
  gawk,
  gnugrep,
  kmod,
  makeWrapper,
}:
stdenv.mkDerivation {
  pname = "r9700-tune-module";
  version = "0.5-${kernel.modDirVersion}";

  src = fetchFromGitHub {
    owner = "arczewski";
    repo = "r9700-tune";
    rev = "28cae8a7748833749f5737883f3787e6db8fa2e4";
    hash = "sha256-RBnXLX2OPRM/n6OutaO4Jp12XyCUL/Wmepccfe1RI2I=";
  };

  sourceRoot = "source/module";

  nativeBuildInputs = [makeWrapper] ++ kernel.moduleBuildDependencies;

  makeFlags = [
    "KDIR=${kernel.dev}/lib/modules/${kernel.modDirVersion}/build"
  ];

  postPatch = ''
    # Module lives in the store, not /boot; hwmon index is not stable.
    substituteInPlace apply.sh \
      --replace-fail 'MOD=/boot/r9700-tune/r9700_tune.ko' 'MOD=@out@/lib/modules/${kernel.modDirVersion}/extra/r9700_tune.ko' \
      --replace-fail '$GPU/hwmon/hwmon4/power1_cap' '$(ls -d $GPU/hwmon/hwmon*/ | head -1)power1_cap'
    # DRM card numbering is not stable (earth also has an NVIDIA GPU): find the
    # R9700 (Navi 48, 1002:7551) by PCI ID instead of assuming card0.
    substituteInPlace apply.sh \
      --replace-fail 'GPU=/sys/class/drm/card0/device' 'GPU=$(for d in /sys/class/drm/card[0-9]*/device; do [ "$(cat "$d/vendor" 2>/dev/null):$(cat "$d/device" 2>/dev/null)" = "0x1002:0x7551" ] && { echo "$d"; break; }; done)
    [ -n "$GPU" ] || { echo "R9700 (1002:7551) not found - skipping"; exit 0; }'
    substituteInPlace apply.sh --subst-var out
  '';

  installPhase = ''
    runHook preInstall
    install -D r9700_tune.ko $out/lib/modules/${kernel.modDirVersion}/extra/r9700_tune.ko
    install -D apply.sh $out/bin/r9700-tune-apply
    patchShebangs $out/bin
    wrapProgram $out/bin/r9700-tune-apply \
      --prefix PATH : ${lib.makeBinPath [coreutils gawk gnugrep kmod]}
    runHook postInstall
  '';

  meta = {
    description = "Kernel module for SCLK cap, fan curve and power offset on the AMD Radeon AI PRO R9700";
    homepage = "https://github.com/arczewski/r9700-tune";
    license = lib.licenses.gpl2Only;
    platforms = ["x86_64-linux"];
  };
}
