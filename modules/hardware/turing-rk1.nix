{
  config,
  lib,
  pkgs,
  ...
}:

{
  nixpkgs.hostPlatform = lib.mkDefault "aarch64-linux";

  # Mainline Linux kernel (6.18+ in nixos-26.11) with upstream rk3588-turing-rk1 support
  boot.kernelPackages = pkgs.linuxPackages;

  hardware.deviceTree = {
    enable = true;
    name = "rockchip/rk3588-turing-rk1.dtb";
  };

  # Matches upstream rk3588-turing-rk1.dts stdout-path ("serial9:115200n8")
  # so Turing Pi BMC UART (tpi uart -n 1 get) shows full boot and console logs
  boot.kernelParams = [
    "console=ttyS9,115200n8"
    "console=tty0"
  ];

  # Ensure PCIe Gen3 NVMe, eMMC, and onboard GbE drivers are available in stage-1
  boot.initrd.availableKernelModules = [
    "nvme"
    "pcie_dw_rockchip"
    "phy_rockchip_snps_pcie3"
    "phy_rockchip_naneng_combphy"
    "dw_mmc_rockchip"
    "sdhci_dwcmshc"
    "stmmac_platform"
    "dwmac_rk"
  ];

  # U-Boot EFI lives in raw sectors on eMMC (mmcblk0) and boots EFI/BOOT/BOOTAA64.EFI
  # from NVMe. U-Boot does not reliably persist runtime EFI variables from Linux.
  boot.loader = {
    systemd-boot = {
      enable = true;
      configurationLimit = 10;
    };
    efi = {
      canTouchEfiVariables = false;
      efiSysMountPoint = "/boot";
    };
  };

  hardware.enableRedistributableFirmware = true;
  services.fstrim.enable = true;
}
