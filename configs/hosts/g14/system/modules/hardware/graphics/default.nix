{
  flake.modules.nixos.g14-graphics = {
    # Graphic Settings
    hardware.graphics = {
      enable = true;
      enable32Bit = true;
    };

    hardware.amdgpu.overdrive = {
      enable = true;
      ppfeaturemask = "0xffffffff";
    };

    # Kernel 7.x cut the compute-queue timeout from 60 s to 2 s; long llama.cpp
    # prompts exceed it and the dGPU is reset. Order: gfx,compute,sdma,video (ms).
    boot.kernelParams = ["amdgpu.lockup_timeout=10000,60000,10000,10000"];
  };
}
