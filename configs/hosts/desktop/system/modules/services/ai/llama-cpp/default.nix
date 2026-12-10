{inputs, ...}: {
  flake.modules.nixos.desktop-llama-cpp = {
    lib,
    pkgs,
    ...
  }: let
    # ik_llama.cpp: a llama.cpp fork with faster CPU/GPU MoE offload. It is
    # not in nixpkgs, so build its own Nix expression with this system's pkgs.
    ik-llama-cpp =
      ((pkgs.callPackage "${inputs.ik-llama-cpp-src}/.devops/nix/scope.nix" {}).llama-cpp.override {
        useCuda = true;
        # Upstream's defaults use deprecated stdenv.isDarwin/isAarch64 and
        # cudaPackages.cuda_cccl (an alias of cccl); override them to silence
        # the evaluation warnings without changing the build.
        useMetalKit = false;
        cudaPackages = pkgs.cudaPackages // {cuda_cccl = pkgs.cudaPackages.cccl;};
        effectiveStdenv = pkgs.cudaPackages.backendStdenv // {inherit (pkgs.stdenv.hostPlatform) isDarwin;};
      }).overrideAttrs (old: {
        # Upstream stops at AVX2 and builds every CUDA arch. The experts run on
        # the 7950X3D (Zen 4), and the RTX 4070 Ti SUPER is sm_89. GGML_AVX512
        # alone fails to compile (the iqk kernels also need AVX512 VL/DQ), and
        # Nix strips -march=native, so name the CPU.
        cmakeFlags =
          old.cmakeFlags
          ++ [
            (lib.cmakeFeature "CMAKE_C_FLAGS" "-march=znver4")
            (lib.cmakeFeature "CMAKE_CXX_FLAGS" "-march=znver4")
            (lib.cmakeFeature "CMAKE_CUDA_ARCHITECTURES" "89")
          ];
      });
  in {
    services.llama-cpp = {
      enable = true;
      package = ik-llama-cpp;

      # Each key becomes a llama-server flag. Nix does not check them.
      settings = {
        host = "127.0.0.1";
        port = 8080;

        # GGUF of OBLITERATUS/Qwen4-35B-A3B-OBLITERATED. Downloaded on first
        # start into LLAMA_CACHE (/var/cache/llama-cpp).
        hf-repo = "mradermacher/Qwen4-35B-A3B-OBLITERATED-i1-GGUF";
        hf-file = "Qwen4-35B-A3B-OBLITERATED.i1-IQ4_XS.gguf";
        # This GGUF has no EOS or chat template: llama.cpp falls back to ","
        # as EOS (replies stop at the first comma) and a plain ChatML
        # template. The OBLITERATUS repo's template never writes </think>,
        # so the server cannot split reasoning from the answer; the base
        # model's official template can.
        override-kv = "tokenizer.ggml.eos_token_id=int:248046"; # <|im_end|>
        chat-template-file = pkgs.fetchurl {
          url = "https://huggingface.co/Qwen/Qwen4-35B-A3B/resolve/c93e56b88723044caa5fb44d752795e41f7a0cc8/tokenizer-compat/chat_template.jinja";
          hash = "sha256-M9j+HLxJszIK9K/lSwC5yxTb8mdF4ihPpgG79G65WOA=";
        };
        # Return thinking as reasoning_content instead of inside the reply.
        reasoning-format = "deepseek";
        # The template defaults to "high" when a client sends no effort.
        reasoning-effort = "low";
        # Hard cap on thinking tokens; uncomment if turns still spiral.
        # reasoning-budget = 8192;

        # KV cache measured at 1.3 GB VRAM per 64k tokens in f16; q8_0 halves
        # that, so 400k needs about 4 GB.
        ctx-size = 409600;
        cache-type-k = "q8_0";
        cache-type-v = "q8_0";
        n-gpu-layers = 99;
        # shortcut: every layer's experts stay in RAM; swap for n-cpu-moe once
        # VRAM headroom is measured.
        cpu-moe = true;
        # Keeps the large per-layer embedding table on disk instead of RAM.
        defer-ple = true;
        flash-attn = "on";
        jinja = true;

        # Thinking-mode sampling from the model card; clients may override.
        temp = 0.7;
        top-p = 0.95;
        min-p = 0.08;
        top-k = 0;
      };
    };
  };
}
