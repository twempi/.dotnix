{
  config,
  inputs,
  withSystem,
  ...
}: let
  inherit (config.flake.modules) homeManager;
in {
  flake.homeConfigurations.edward-desktop = withSystem "x86_64-linux" ({pkgs, ...}:
    inputs.home-manager.lib.homeManagerConfiguration {
      inherit pkgs;
      modules = [
        homeManager.desktop
        homeManager.stylix
      ];
    });

  flake.modules.homeManager.desktop = {
    imports = with homeManager; [
      profile-desktop
      desktop-hyprland
      desktop-sway
      desktop-graphics-tools
      desktop-sioyek
    ];

    _module.args.hostname = "desktop";

    # ik_llama.cpp from desktop-llama-cpp, listed in the model picker; the default model is unchanged.
    services.hermes-agent.settings.providers.llama-cpp = {
      name = "llama.cpp (local)";
      api = "http://127.0.0.1:8080/v1";
      # The Qwen4 chat template rejects Hermes' default "medium" effort (HTTP 500).
      models."/var/cache/llama-cpp/Qwen4-35B-A3B-Uncensored-Heretic-v3-UD-Q4_K_XL-00001-of-00002.gguf".reasoning_efforts = ["low" "high" "xhigh"];
    };
  };
}
