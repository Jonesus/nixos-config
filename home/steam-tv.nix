{ pkgs, ... }:
# "Steam (TV)": Steam in Big Picture, inside a nested 1920x1080 gamescope with
# Steam integration, for streaming to the Frame TV (Tizen Steam Link).
#
# Steam can't capture the niri desktop: its X11 capture (through
# xwayland-satellite) gets one frame and freezes, and its PipeWire capture
# can't take niri's NVIDIA DMA-BUF-only screencast ("no more input formats").
# Inside gamescope, Steam captures gamescope's own output, as on the Steam Deck.
#
# Steam runs one instance at a time: this quits a running desktop Steam first.
let
  steam-tv = pkgs.writeShellScriptBin "steam-tv" ''
    if pgrep -x steam >/dev/null || pgrep -f 'steamrt64/steam ' >/dev/null; then
      steam -shutdown >/dev/null 2>&1
      for _ in $(seq 30); do
        pgrep -f 'steamrt64/steam ' >/dev/null || break
        sleep 1
      done
    fi
    # Steam's Mesa libgbm only searches Mesa's own backend dir; without the
    # NVIDIA backend it can't create a GBM device, can't take gamescope's
    # DMA-BUF frames ("no more input formats") and streams a black screen.
    export GBM_BACKENDS_PATH=/run/opengl-driver/lib/gbm
    # Steam captures the PipeWire node named "gamescope", but the NixOS wrapper
    # makes gamescope publish it as ".gamescope-wrapped"; Steam then falls back
    # to another video source (the webcam) and the TV stays black. Name it for
    # gamescope only, not for Steam's own streams.
    PIPEWIRE_PROPS='{ node.name = "gamescope" }' \
      exec gamescope -W 1920 -H 1080 -w 1920 -h 1080 -r 60 -e -- \
      env -u PIPEWIRE_PROPS steam -gamepadui
  '';
in
{
  home.packages = [ steam-tv ];

  xdg.desktopEntries.steam-tv = {
    name = "Steam (TV)";
    comment = "Steam Big Picture in gamescope, for streaming to the TV";
    exec = "steam-tv";
    icon = "steam";
    categories = [ "Game" ];
  };
}
