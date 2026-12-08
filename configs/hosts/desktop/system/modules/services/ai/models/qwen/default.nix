{
  flake.modules.nixos.desktop-ollama = {
    lib,
    pkgs,
    ...
  }: let
    # GGUF of OBLITERATUS/Qwen4-35B-A3B-OBLITERATED (that repo is safetensors
    # only). Qwen4 needs Ollama >= 0.40.21.
    baseModel = "hf.co/mradermacher/Qwen4-35B-A3B-OBLITERATED-i1-GGUF:IQ4_XS";

    modelName = "qwen4-local";

    # Thinking-mode sampling from the model card. Only 10 of 40 layers keep a
    # KV cache, so 64k context stays small next to the MoE weights spilling to
    # RAM. num_predict covers the thinking tokens.
    modelfile = pkgs.writeText "qwen4-local-Modelfile" ''
      FROM ${baseModel}

      PARAMETER temperature 0.7
      PARAMETER top_k 0
      PARAMETER top_p 0.95
      PARAMETER min_p 0.08
      PARAMETER repeat_penalty 1.0
      PARAMETER num_ctx 65536
      PARAMETER num_predict 16384

      SYSTEM """
      ${lib.trim (builtins.readFile ../system-prompt.txt)}
      """
    '';
  in {
    systemd.services.ollama-custom-model.script = ''
      ollama pull ${lib.escapeShellArg baseModel}

      ollama create ${lib.escapeShellArg modelName} \
        --file ${modelfile}
    '';
  };
}
