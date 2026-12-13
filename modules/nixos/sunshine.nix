{ config, lib, pkgs, ... }:
# Sunshine game streaming (for Moonlight on the Frame TV), on a virtual display.
#
# niri can't create virtual outputs, and KMS capture would grab the ultrawide.
# Instead Sunshine runs inside its own headless sway: a 1920x1080 output that
# exists only in memory, rendered on the NVIDIA GPU. Sunshine captures it with
# wlr-screencopy and encodes with NVENC; the "Steam Big Picture" app starts
# Steam inside it. The niri desktop is left alone.
#
# Input: gamepads from Moonlight become virtual controllers that games read
# directly. Moonlight's virtual mouse/keyboard are uinput devices too, so niri
# picks those up (they act on the desktop, not the stream).
#
# Pair the TV at https://localhost:47990 (create a login on first visit, then
# enter the PIN that Moonlight shows).
let
  cfg = config.services.sunshine;
  sunshineConf = (pkgs.formats.keyValue { }).generate "sunshine.conf" cfg.settings;
  steam = config.programs.steam.package;

  # Steam runs one instance at a time: quit the desktop one first.
  steamBigPicture = pkgs.writeShellScript "sunshine-steam" ''
    # Sunshine needs the driver's libcuda; Steam and games must not inherit it.
    unset LD_LIBRARY_PATH
    if ${pkgs.procps}/bin/pgrep -f 'steamrt64/steam ' >/dev/null; then
      ${steam}/bin/steam -shutdown >/dev/null 2>&1
      for _ in $(seq 30); do
        ${pkgs.procps}/bin/pgrep -f 'steamrt64/steam ' >/dev/null || break
        sleep 1
      done
    fi
    exec ${steam}/bin/steam -gamepadui
  '';

  swayConfig = pkgs.writeText "sunshine-sway.conf" ''
    output HEADLESS-1 mode 1920x1080@60Hz bg #000000 solid_color
    default_border none
    # Sunshine's NVENC path dlopens libcuda from the driver. When Sunshine
    # exits, take the headless display down with it so systemd restarts both.
    exec env LD_LIBRARY_PATH=/run/opengl-driver/lib ${lib.getExe cfg.package} ${sunshineConf}; swaymsg exit
  '';

  sunshineHeadless = pkgs.writeShellScript "sunshine-headless" ''
    # Don't attach to the niri session; sway sets its own WAYLAND_DISPLAY and
    # DISPLAY (Xwayland, for Steam) for everything it starts.
    unset WAYLAND_DISPLAY DISPLAY NIRI_SOCKET SWAYSOCK
    export WLR_BACKENDS=headless
    export WLR_RENDER_DRM_DEVICE=/dev/dri/renderD128
    exec ${pkgs.sway}/bin/sway --unsupported-gpu -c ${swayConfig}
  '';
in
{
  services.sunshine = {
    enable = true;
    openFirewall = true;
    autoStart = true;
    settings = {
      sunshine_name = "desktop";
      capture = "wlr";
      encoder = "nvenc";
    };
    applications.apps = [
      {
        name = "Steam Big Picture";
        cmd = "${steamBigPicture}";
        image-path = "steam.png";
        # Quit Steam when the stream ends, so the desktop can start it again.
        prep-cmd = [
          {
            do = "";
            undo = "${steam}/bin/steam -shutdown";
          }
        ];
      }
    ];
  };

  systemd.user.services.sunshine.serviceConfig.ExecStart = lib.mkForce "${sunshineHeadless}";
}
