{ pkgs, ... }:
{
  # Only the package and a few extensions are managed; settings.json stays
  # writable so Settings Sync / the UI keep working.
  programs.vscode = {
    enable = true;
    package = pkgs.vscode;
    profiles.default.extensions = with pkgs.vscode-extensions; [
      anthropic.claude-code
      jnoortheen.nix-ide
      mkhl.direnv
      rust-lang.rust-analyzer
      tamasfe.even-better-toml
      ms-vscode-remote.remote-ssh
      ms-vscode-remote.remote-ssh-edit
      ms-vscode-remote.remote-containers
      vscodevim.vim
    ];
  };
}
