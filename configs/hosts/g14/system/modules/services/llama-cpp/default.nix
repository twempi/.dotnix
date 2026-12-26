{
  flake.modules.nixos.g14-llama-cpp = {
    lib,
    pkgs,
    ...
  }: {
    services.llama-cpp = {
      enable = true;
      package = pkgs.llama-cpp-vulkan;

      # Each key becomes a llama-server flag. Nix does not check them.
      settings = {
        host = "127.0.0.1";
        port = 8080;

        # Downloaded on first start into LLAMA_CACHE (/var/cache/llama-cpp).
        hf-repo = "HauhauCS/Qwen3.6-35B-A3B-Uncensored-HauhauCS-Aggressive";
        hf-file = "Qwen3.6-35B-A3B-Uncensored-HauhauCS-Aggressive-Q4_K_M.gguf";
        # Pin the base model's official template rather than the finetune's copy,
        # so the server can split reasoning from the answer.
        chat-template-file = pkgs.fetchurl {
          url = "https://huggingface.co/Qwen/Qwen3.6-35B-A3B/resolve/345d467b117d1fd5eda9b879a5988de9ae5f47a7/chat_template.jinja";
          hash = "sha256-G4NhVlzDXUdVHTQiFM/zQcDxqWhc5SnHzjHeDtNhYkg=";
        };
        reasoning-format = "deepseek";

        # The RX 6700S only; Vulkan0 is the 680M iGPU, which shares system RAM.
        # shortcut: Vulkan index order is assumed stable, check `llama-server --list-devices` if it moves.
        device = "Vulkan1";
        # --fit (on by default) places the MoE experts that don't fit in 8 GB VRAM into RAM.
        # Leave more VRAM for model weights while staying above Hermes's 64,000-token minimum.
        ctx-size = 65536;
        parallel = 1;
        # ubatch stays at the default 512: amdgpu.lockup_timeout in g14-graphics covers long submissions.
        cache-type-k = "q8_0";
        cache-type-v = "q8_0";
        flash-attn = "on";
        jinja = true;

        # Thinking-mode sampling for general tasks, from the model card.
        temp = 1.0;
        top-p = 0.95;
        top-k = 20;
        min-p = 0;
        presence-penalty = 1.5;
      };
    };

    # Holds ~21 GB of RAM and wakes the dGPU: start on demand with
    # `sudo systemctl start llama-cpp`.
    systemd.services.llama-cpp.wantedBy = lib.mkForce [];
    # Come back quickly after a crash instead of the module's 5 min delay.
    systemd.services.llama-cpp.serviceConfig.RestartSec = lib.mkForce "10s";
  };
}
