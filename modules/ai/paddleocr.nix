let
  module = {pkgs, ...}: let
    # nixpkgs currently ships PaddleOCR 3.7.x. That release already supports the
    # `llama-cpp-server` VL recognition backend, but only document-parsing
    # pipeline versions v1/v1.5/v1.6. PaddleOCR-VL-1.8 (`--pipeline_version
    # v1.8`, PP-DocLayoutV4) needs PaddleOCR 3.8, which is not in nixpkgs yet.
    # See ./llama-swap.nix for the matching GGUF recognition server.
    paddleocr = pkgs.python314Packages.paddleocr;

    # Client wrapper that points the document parser at the PaddleOCR-VL GGUF
    # server managed by llama-swap. Pipeline/task flags are left to the caller,
    # e.g.:
    #   paddleocr-vl --input page.png --save_path ./output
    #   paddleocr-vl --input page.png --pipeline_version v1.6 --save_path ./output
    paddleocr-vl = pkgs.writeShellApplication {
      name = "paddleocr-vl";
      runtimeInputs = [paddleocr];
      text = ''
        exec paddleocr doc_parser \
          --vl_rec_backend llama-cpp-server \
          --vl_rec_server_url "http://127.0.0.1:8724/v1" \
          --vl_rec_api_model_name "PaddleOCR-VL-1.8-0.9B" \
          "$@"
      '';
    };
  in {
    environment.systemPackages = [
      paddleocr
      paddleocr-vl
    ];
  };
in {
  flake.modules.nixos = {
    aiPaddleocr = module;
    aiServer = module;
  };
}
