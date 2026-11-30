{
  flake.modules.nixos.desktop-comfyui = {
    config,
    lib,
    pkgs,
    ...
  }: let
    cfg = config.services.comfyui;
    workflow = ./qwen-image-turbo-edit.json;
    diffusion = "qwen_image_2.1_turbo_int8_convrot.safetensors";
    encoder = "qwen3vl_8b_int8_convrot.safetensors";
    vae = "qwen_image_2.1_vae_bf16.safetensors";
    modelFile = directory: name: {
      source = "${directory}/${name}";
      destination = "models/${directory}/${name}";
    };
    modelManifest = pkgs.writeText "comfyui-qwen-models.json" (builtins.toJSON {
      repository = "Comfy-Org/Qwen-Image-2.1";
      revision = "aacf31a6d48e707f352ecba714cee0680da3479b";
      data_directory = cfg.dataDir;
      files = [
        (modelFile "diffusion_models" diffusion)
        (modelFile "text_encoders" encoder)
        (modelFile "vae" vae)
      ];
    });

    # The check only needs the loader inputs, not an executable workflow.
    loaderCheck = pkgs.writeText "comfyui-qwen-loaders.json" (builtins.toJSON {
      diffusion = {
        class_type = "UNETLoader";
        inputs = {
          unet_name = diffusion;
          weight_dtype = "default";
        };
      };
      encoder = {
        class_type = "CLIPLoader";
        inputs = {
          clip_name = encoder;
          type = "qwen_image";
        };
      };
      vae = {
        class_type = "VAELoader";
        inputs.vae_name = vae;
      };
    });
    checker = pkgs.writeShellScriptBin "comfyui-qwen-check" ''
      exec ${pkgs.python3}/bin/python3 ${../../comfyui/check-comfyui.py} \
        --url http://127.0.0.1:${toString cfg.port} \
        --workflow ${loaderCheck}
    '';
  in {
    environment.systemPackages = [checker];
    environment.etc."comfyui/qwen-image-turbo-edit.json".source = workflow;

    systemd.services.comfyui-qwen-models = {
      description = "Download and verify Qwen-Image-2.1-Turbo model components";
      wantedBy = ["multi-user.target"];
      wants = ["network-online.target"];
      after = ["network-online.target"];
      environment = {
        PYTHONUNBUFFERED = "1";
        SSL_CERT_FILE = "${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt";
      };
      serviceConfig = {
        Type = "exec";
        RemainAfterExit = true;
        User = cfg.user;
        Group = cfg.group;
        StateDirectory = "comfyui";
        StateDirectoryMode = "0750";
        WorkingDirectory = cfg.dataDir;
        ExecStart = "${pkgs.python3}/bin/python3 ${../../comfyui/download-models.py} ${modelManifest}";
        Restart = "on-failure";
        RestartSec = "30s";
        UMask = "0027";
      };
    };

    systemd.services.comfyui.preStart = lib.mkAfter ''
      ${pkgs.coreutils}/bin/install -D -m 0644 \
        ${workflow} \
        ${lib.escapeShellArg "${cfg.dataDir}/user/default/workflows/qwen-image-turbo-edit.json"}
    '';
  };
}
