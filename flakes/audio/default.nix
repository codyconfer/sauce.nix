{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.sauce;
  desktop = cfg.machineRole != "server";
  workstation = desktop && cfg.machineRole == "workstation";
in
{
  config = lib.mkIf cfg.enable (
    lib.mkMerge [
      (lib.mkIf workstation {
        hardware.rtl-sdr.enable = lib.mkDefault true;
        users.users.${cfg.system.user}.extraGroups = lib.optional config.hardware.rtl-sdr.enable "plugdev";
        hardware.bluetooth = {
          enable = lib.mkDefault true;
          powerOnBoot = lib.mkDefault true;
        };
        # USB MIDI devices use the kernel's snd-usb-audio driver automatically.
        boot.kernelModules = [
          "snd-seq"
          "snd-rawmidi"
          # Load HDA audio and HDMI/DisplayPort audio codecs on workstations.
          "snd_hda_intel"
          "snd_hda_codec_hdmi"
        ];
        environment.systemPackages = with pkgs; [
          alsa-utils
          pipewire.jack # Run JACK applications with pw-jack instead of a global LD_LIBRARY_PATH.
          qpwgraph
        ];
        services.pipewire = {
          wireplumber = {
            enable = true;
            extraConfig."51-sauce-audio" = {
              "monitor.bluez.properties"."bluez5.enable-msbc" = true;
              "wireplumber.settings"."bluetooth.autoswitch-to-headset-profile" = lib.mkDefault true;
              "wireplumber.profiles".main."monitor.alsa-midi" = "required";
            };
          };
          extraConfig.jack."20-sauce-midi"."jack.properties"."jack.show-midi" = true;
        };
      })
      (lib.mkIf desktop {
        services.libinput.enable = true;
        environment.systemPackages = [ pkgs.xinput ];
        hardware.graphics.enable = true;
        security.rtkit.enable = true;
        services.pipewire = {
          enable = true;
          alsa.enable = true;
          pulse.enable = true;
        };
      })
    ]
  );
}
