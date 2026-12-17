# Kyocera TASKalfa/CS 6053ci / 6003i series (Kyodialog 4) CUPS driver.
#
# Usage in configuration.nix:
#   imports = [ ./kyocera-kyodialog.nix ];
#   hardware.kyocera-kyodialog.enable = true;
#
# First make the proprietary deb available to the store once:
#   nix-store --add-fixed sha256 \
#     .../Debian/kyodialog_amd64/kyodialog_4.0-1_amd64.deb
#
# Only the CUPS filter + PPDs are installed. The Qt4 GUI (kyodialog4) and the
# python2-based watermark pre-filter are not packaged (Qt4/python2 are gone
# from nixpkgs); normal printing uses only kyofilter_E.
let
  module = {
    config,
    lib,
    pkgs,
    ...
  }: let
    cfg = config.hardware.kyocera-kyodialog;

    kyodialog = pkgs.stdenv.mkDerivation {
      pname = "kyodialog";
      version = "4.0-1";

      src = pkgs.requireFile {
        name = "kyodialog_4.0-1_amd64.deb";
        sha256 = "sha256-KvT+9Ig+1dokqZLjTnETAaLBDbj4xDoDzdm2hiwA4/8=";
        message = ''
          Proprietary Kyocera driver. Add it to the store with:
            nix-store --add-fixed sha256 /home/evanaze/Downloads/6053ci_6003i_Series_Linux_tar/6053ci_6003i_Series_Linux/Debian/kyodialog_amd64/kyodialog_4.0-1_amd64.deb
        '';
      };

      nativeBuildInputs = [
        pkgs.dpkg
        pkgs.autoPatchelfHook
      ];
      buildInputs = [
        pkgs.cups
        pkgs.zlib
        pkgs.stdenv.cc.cc.lib
      ];

      unpackPhase = "dpkg-deb -x $src .";
      dontConfigure = true;
      dontBuild = true;

      installPhase = ''
        runHook preInstall

        install -Dm755 usr/lib/cups/filter/kyofilter_E     $out/lib/cups/filter/kyofilter_E
        install -Dm755 usr/lib/cups/filter/kyofilter_pdf_E $out/lib/cups/filter/kyofilter_pdf_E
        install -Dm755 usr/lib/cups/filter/kyofilter_ras_E $out/lib/cups/filter/kyofilter_ras_E

        mkdir -p $out/share/cups/model/kyocera
        cp usr/share/kyocera/ppd4/*.ppd $out/share/cups/model/kyocera/
        # CUPS resolves bare filter names against its ServerBin filter dirs
        sed -i 's|/usr/lib/cups/filter/||' $out/share/cups/model/kyocera/*.ppd

        install -Dm644 usr/share/doc/kyodialog/copyright $out/share/doc/kyodialog/copyright

        runHook postInstall
      '';

      meta = {
        description = "Kyocera CUPS filter and PPDs for TASKalfa/CS 6053ci, 6003i series";
        homepage = "https://www.kyoceradocumentsolutions.com";
        license = lib.licenses.unfree;
        platforms = ["x86_64-linux"];
        sourceProvenance = [lib.sourceTypes.binaryNativeCode];
      };
    };
  in {
    options.hardware.kyocera-kyodialog.enable = lib.mkEnableOption "Kyocera Kyodialog 4 CUPS driver (6053ci/6003i series)";

    config = lib.mkIf cfg.enable {
      nixpkgs.config.allowUnfreePredicate = pkg: (lib.getName pkg) == "kyodialog";

      services.printing.enable = true;
      services.printing.drivers = [kyodialog];

      # The filter reads/writes per-printer settings under /usr/share/kyocera
      systemd.tmpfiles.rules = ["d /usr/share/kyocera 0777 root root -"];

      environment.systemPackages = [kyodialog];
    };
  };
in {
  flake.modules.nixos = {
    hardwareKyoceraPrinter = module;
    hardwareMars = module;
  };
}
