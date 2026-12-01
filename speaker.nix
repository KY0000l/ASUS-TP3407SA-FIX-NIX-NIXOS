{ config, lib, pkgs, ... }:

let
  sound-fix = pkgs.rustPlatform.buildRustPackage {
    pname = "asus-sound-fix";
    version = "0.1.3";
    src = lib.cleanSource ./sound-fix;
    cargoLock.lockFile = ./sound-fix/Cargo.lock;
    meta = {
      description = "TAS2781 speaker amplifier setup for the ASUS Vivobook S14 Flip TP3407SA";
      license = lib.licenses.gpl3Only;
      mainProgram = "sound-fix";
      platforms = [ "x86_64-linux" ];
    };
  };

  waitForSound = pkgs.writeShellScript "wait-for-sound" ''
    for _ in $(seq 1 60); do
      if [ -e /dev/snd/controlC0 ]; then
        sleep 1
        exit 0
      fi
      sleep 0.5
    done
    echo "sound card did not appear" >&2
    exit 1
  '';
in
lib.mkIf config.hardware.asusfix.speaker.enable {
  hardware.i2c.enable = true;

  systemd.services.asus-sound-fix = {
    description = "ASUS Vivobook S14 Flip TP3407SA speaker fix";
    wantedBy = [ "multi-user.target" "post-resume.target" ];
    after = [ "sound.target" "post-resume.target" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStartPre = waitForSound;
      ExecStart = [
        "-${sound-fix}/bin/sound-fix"
        "${pkgs.coreutils}/bin/sleep 5"
        "${sound-fix}/bin/sound-fix"
      ];
    };
  };
}
