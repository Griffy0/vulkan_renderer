{ pkgs ? import <nixpkgs> {} }:
let
  dir = toString ./.;
  loader = "${pkgs.glibc}/lib/ld-linux-x86-64.so.2";
in pkgs.mkShell {
  packages = [
    (pkgs.writeShellScriptBin "run-engine" ''
      cd "${dir}" || exit 1
      exec ${loader} --library-path "${pkgs.sdl3}/lib:${pkgs.vulkan-loader}/lib:${dir}" ./@NAME@ "$@"
    '')
  ];
  shellHook = ''
    echo "NixOS: run the game with  run-engine"
  '';
}
