{inputs, ...}: {
  flake.modules.homeManager.hermes-agent = {
    config,
    lib,
    pkgs,
    ...
  }: let
    reaPlugins = pkgs.fetchFromGitHub {
      owner = "NousResearch";
      repo = "hermes-official-plugins";
      rev = "1690b63a4790cb821fb6a319ba524815d4e09411";
      hash = "sha256-F9Q0ltt5lwH/L6+boUYn1VTbeyiPhSG8viWfPmXZUO4=";
    };
    # Hermes forwards only a few env vars to MCP servers, so REA's Ghidra/JDK paths go in its mcp.json.
    reaPlugin = pkgs.runCommand "hermes-rea" {nativeBuildInputs = [pkgs.jq];} ''
      cp -r ${reaPlugins}/rea $out
      chmod u+w $out $out/mcp.json
      jq '.mcpServers.rea.env += {GHIDRA_INSTALL_DIR: "${pkgs.ghidra}/lib/ghidra", JAVA_HOME: "${pkgs.jdk21}/lib/openjdk"}' \
        ${reaPlugins}/rea/mcp.json > $out/mcp.json
    '';
    memoryWikiPlugins = pkgs.fetchFromGitHub {
      owner = "NousResearch";
      repo = "hermes-official-plugins";
      rev = "e7a218f26db88426ab3e7376f0e000b6e356f5e7";
      hash = "sha256-zDjiWUVmWUPAyasy74mUuh+d/dpBi1SBh7GZvuTjxcI=";
    };
    humanizerSrc = pkgs.fetchFromGitHub {
      owner = "blader";
      repo = "humanizer";
      rev = "b48c832f0f809c1b5658edbb838c2521b72f2413";
      hash = "sha256-brVRFNvqMttKMZdlxrgmU01VOlxbyU6zQ8zd6qT4eZ8=";
    };
    # Upstream ships a standalone skill, not a Hermes plugin.
    humanizerPlugin = pkgs.runCommand "hermes-humanizer-4.0.0" {} ''
      mkdir -p "$out/skills/humanizer"
      cp ${humanizerSrc}/SKILL.md "$out/skills/humanizer/"
      cp ${humanizerSrc}/LICENSE "$out/"
      cat > "$out/plugin.yaml" <<'EOF'
      name: humanizer
      version: 4.0.0
      description: Upstream Humanizer writing skill by blader.
      provides_skills:
        - humanizer
      EOF
      cat > "$out/__init__.py" <<'EOF'
      from pathlib import Path


      def register(ctx):
          ctx.register_skill("humanizer", Path(__file__).parent / "skills/humanizer/SKILL.md")
      EOF
    '';
    # Official optional skill from the pinned hermes-agent input, so it updates with Hermes.
    grillMePlugin = pkgs.runCommand "hermes-grill-me" {} ''
      mkdir -p "$out/skills"
      cp -r ${inputs.hermes-agent}/optional-skills/software-development/grill-me "$out/skills/"
      cat > "$out/plugin.yaml" <<'EOF'
      name: grill-me
      version: 2.0.0
      description: Official Hermes optional grill-me skill (adversarial plan interview).
      provides_skills:
        - grill-me
      EOF
      cat > "$out/__init__.py" <<'EOF'
      from pathlib import Path


      def register(ctx):
          ctx.register_skill("grill-me", Path(__file__).parent / "skills/grill-me/SKILL.md")
      EOF
    '';
    # Catalog pin of advanced-delegation 1.2.0 (model_map routes for delegate_task).
    advancedDelegationSrc = pkgs.fetchFromGitHub {
      owner = "NousResearch";
      repo = "hermes-official-plugins";
      rev = "610da681bc9d1ce86b7ce600ace33d3e614d09c9";
      hash = "sha256-Jdq7RHXyyBrXOdItVBLtXYbY/okv5hKpddZA2h1Yf8k=";
    };
    # The Nix-built core reports version 0.0.0, which fails the manifest's requires_hermes >=0.22.5
    # gate even though the pinned core has the delegation-provider seam that gate stands for.
    advancedDelegationPlugin = pkgs.runCommand "hermes-advanced-delegation-1.2.0" {} ''
      cp -r ${advancedDelegationSrc}/advanced-delegation $out
      chmod u+w $out $out/plugin.yaml
      sed -i '/^requires_hermes:/d' $out/plugin.yaml
    '';
    # The Hermes plugin and its HTTP client; keep in step with the t480s-hindsight server image.
    hindsightSrc = pkgs.fetchFromGitHub {
      owner = "vectorize-io";
      repo = "hindsight";
      rev = "62a03bfc96f175e9ac155acc72f292bed9ac4449";
      hash = "sha256-CeRQaIr3tRQ7HXbkwuKBCZ7MPa/t4zIjAkcb+oMA8fg=";
    };
    # Desktop half only: repeating alerts for approvals and questions. Commit reviewed by the marketplace (v1.5.3).
    attentionSrc = pkgs.fetchFromGitHub {
      owner = "xraysight";
      repo = "hermes-attention";
      rev = "208b8053a117725535a3d3f7c836bcc4ba3f804b";
      hash = "sha256-LAXgwA+QC3Ad/+dCvF7OpZXszFRbl/2AJVm6losIpXk=";
    };
    hermesPython = config.services.hermes-agent.package.python;
    hindsightClient = hermesPython.pkgs.buildPythonPackage {
      pname = "hindsight-client";
      version = "1.2.3";
      pyproject = true;
      src = "${hindsightSrc}/hindsight-clients/python";
      build-system = [hermesPython.pkgs.hatchling];
      # Its dependencies (aiohttp, pydantic, ...) are already in Hermes' sealed venv;
      # propagating nixpkgs copies would fail the module's package collision check.
      dontCheckRuntimeDeps = true;
    };
  in {
    imports = [
      inputs.hermes-agent.homeManagerModules.default
      # Desktop sessions need model.default; with nous.guest off there is no trial-model fallback.
      # settings merges with recursiveUpdate in definition order (mkDefault is not resolved inside it),
      # so mkBefore lets a host's own settings.model and settings.delegation (t480s) win. /model still switches per session.
      {
        services.hermes-agent.settings = lib.mkBefore {
          model = {
            default = "gpt-6.2-sol";
            provider = "openai-codex";
            base_url = "https://chatgpt.com/backend-api/codex";
          };

          # Routes cheapest first (the plugin's model-routing skill reads them as a ladder).
          # Only names and descriptions reach the model; a route without credentials on a host is refused, not rerouted.
          delegation = {
            backend = "model_map";
            backends.model_map = {
              default = "standard";
              options = [
                {
                  name = "fast";
                  description = "Quick and cheap: reading or transcribing screenshots and images, lookups, summaries, mechanical edits.";
                  provider = "openai-codex";
                  model = "gpt-6.2-sol";
                  reasoning_effort = "low";
                }
                {
                  name = "standard";
                  description = "Default: normal coding and userscript changes, writing notes or study-guide sections, web research.";
                  provider = "openai-codex";
                  model = "gpt-6.2-sol";
                  reasoning_effort = "medium";
                }
                {
                  name = "deep";
                  description = "Slow and costly: hard debugging, tricky multi-file changes, checking homework or exam solutions, design decisions.";
                  provider = "anthropic";
                  model = "claude-opus-5-5";
                  reasoning_effort = "high";
                }
              ];
            };
          };
        };
      }
    ];

    programs.hermes-agent = {
      enable = true;
      desktop = {
        enable = lib.mkDefault true;
      };
    };

    # No gateway or backend here: this only writes config.yaml, SOUL.md and the
    # Hindsight config into ~/.hermes. Hosts that run a gateway enable it themselves.
    services.hermes-agent = {
      enable = true;

      extraPythonPackages = [hindsightClient];

      settings = {
        timezone = "America/Los_Angeles";
        nous.guest = false;

        approvals.mode = "smart";

        agent.reasoning_effort = "medium";
        # Seconds to wait for an answer to a clarifying question (0 or less = no timeout).
        agent.clarify_timeout = 600;

        memory = {
          memory_enabled = true;
          user_profile_enabled = true;
          write_approval = false;
          # One shared memory bank on t480s (t480s-hindsight), used by every machine.
          provider = "hindsight";
        };

        # Synced between machines by the hermes-skills Syncthing folder.
        skills.create_dir = "${config.home.homeDirectory}/Documents/hermes-skills";

        # OpenAI Native search cannot read pages. Firecrawl is the documented
        # default extractor and works without a key when selected.
        web.extract_backend = "firecrawl";

        # Plugins are opt-in. This list replaces one written by `hermes plugins enable`.
        plugins.enabled = ["ponytail" "humanizer" "grill-me" "advanced-delegation"];
      };

      # Hermes reads SOUL.md from HERMES_HOME. Replaced on every activation.
      hermesHomeFiles."SOUL.md" = ./SOUL.md;

      hermesHomeFiles."hindsight/config.json" = lib.mkDefault (builtins.toJSON {
        mode = "local_external";
        api_url = "https://hindsight.tailae03d0.ts.net:8888";
        bank_id = "hermes";
      });
    };

    # The generated gateway command uses python -I, which ignores the wrapper's PYTHONPATH.
    xdg.configFile."systemd/user/hermes-gateway.service.d/hindsight.conf" = lib.mkIf config.programs.hermes-agent.desktop.enable {
      text = ''
        [Service]
        ExecStart=
        ExecStart=${config.home.profileDirectory}/bin/hermes gateway run
        # The generated unit's FHS-only PATH hides NixOS tools (ps etc.) from the gateway and its MCP servers.
        Environment=PATH=${config.home.profileDirectory}/bin:/etc/profiles/per-user/${config.home.username}/bin:/run/current-system/sw/bin:${config.home.homeDirectory}/.local/bin:/usr/bin:/bin
      '';
    };

    # Copied, not linked: Desktop's plugin checks reject symlinks inside plugin folders.
    home.activation.hermesAttention = lib.mkIf config.programs.hermes-agent.desktop.enable (
      lib.hm.dag.entryAfter ["writeBoundary"] ''
        run install -Dm644 ${attentionSrc}/desktop/plugin.js "${config.home.homeDirectory}/.hermes/desktop-plugins/hermes-attention/plugin.js"
      ''
    );

    home.file = {
      ".hermes/plugins/rea".source = reaPlugin;
      ".hermes/plugins/humanizer".source = humanizerPlugin;
      ".hermes/plugins/grill-me".source = grillMePlugin;
      ".hermes/plugins/advanced-delegation".source = advancedDelegationPlugin;
      ".hermes/plugins/memory-wiki".source = "${memoryWikiPlugins}/memory-wiki";
      # Injects the ponytail ruleset before each model call, like the Claude Code and Codex hooks.
      ".hermes/plugins/ponytail".source = inputs.ponytail-plugin;
      # Memory providers are found by directory name, so this is not an extraPlugins entry
      # (those are linked as nix-managed-<name>).
      ".hermes/plugins/hindsight".source = "${hindsightSrc}/hindsight-integrations/hermes";
    };
  };
}
