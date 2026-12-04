{
  boot = {
    supportedFilesystems = [ "ntfs" ];

    loader = {
      grub = {
        enable = true;
        device = "nodev";
        efiSupport = true;
        efiInstallAsRemovable = true;
      };

      efi.canTouchEfiVariables = false;
    };
  };
}
