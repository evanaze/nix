let
  module = {pkgs, ...}: let
    # nixpkgs currently ships PaddleOCR 3.7.x. That release already supports the
    # `llama-cpp-server` VL recognition backend, but only document-parsing
    # pipeline versions v1/v1.5/v1.6. PaddleOCR-VL-1.8 (`--pipeline_version
    # v1.8`, PP-DocLayoutV4) needs PaddleOCR 3.8, which is not in nixpkgs yet.
    # See ./llama-swap.nix for the matching GGUF recognition server.
    # paddlepaddle is disabled on Python >=3.14 (supports 3.12/3.13), so use
    # python313Packages instead of the default python3Packages (3.14).
    paddleocr = pkgs.python313Packages.paddleocr.overridePythonAttrs (old: {
      # nixpkgs ships paddlex with only its base dependencies, but the
      # PaddleOCR-VL doc_parser pipeline requires the paddlex `ocr` extra
      # (paddlex checks distribution metadata at pipeline creation). Add the
      # missing dists here so `paddleocr doc_parser` works out of the box.
      # `openai` is the paddlex `genai-client` extra, required for the
      # llama-cpp-server recognition backend used below.
      dependencies =
        old.dependencies
        ++ (with pkgs.python313Packages; [
          einops
          openai
          ftfy
          imagesize
          jinja2
          latex2mathml
          opencv-contrib-python
          premailer
          pypdfium2
          python-bidi
          regex
          scikit-learn
          sentencepiece
          tiktoken
          tokenizers
        ]);
    });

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
    # paddleocr depends on modelscope, which nixpkgs marks insecure:
    # CVE-2026-84202 unsafe YAML deserialization in model config loading.
    # No fixed upstream release exists yet (affects <=1.40.0). Exposure here is
    # low: we only run the doc_parser against a local llama-cpp-server with
    # GGUF models, never loading untrusted ModelScope-hosted configs.
    nixpkgs.config.permittedInsecurePackages = [
      "python3.13-modelscope-1.39.1"
    ];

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
