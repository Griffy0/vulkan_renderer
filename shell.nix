{ pkgs ? import <nixpkgs> {} }:
let
  mingw = pkgs.pkgsCross.mingwW64;
  mcfgthread = mingw.windows.mcfgthreads;
  sdl3-mingw = pkgs.fetchzip {
    url = "https://github.com/libsdl-org/SDL/releases/download/release-3.4.8/SDL3-devel-3.4.8-mingw.tar.gz";
    sha256 = "sha256-kIG/0jpYC19zzj//lGP/KMFJh37kX7X+yTgapPcqoh8=";
  };
  volk = pkgs.fetchFromGitHub {
    owner = "zeux";
    repo = "volk";
    rev = "1.4.350";
    sha256 = "sha256:1zx1rxs0rmfdzb9l5a1dkxh61pj2qxwq5mf4gs4ig7qk2dd0x6zc";
  };
  gccVersion = pkgs.lib.getVersion pkgs.gcc.cc;
  libstdcxxInc = "${pkgs.gcc.cc}/include/c++/${gccVersion}";
  projectDir = toString ./.;

  # Libraries that get dlopen'd at runtime on Linux (volk -> libvulkan, SDL -> X11/Wayland)
  runtimeLibs = pkgs.lib.makeLibraryPath [
    pkgs.vulkan-loader
    pkgs.sdl3
    pkgs.wayland
    pkgs.libxkbcommon
    pkgs.libGL
    pkgs.libX11
    pkgs.libXcursor
    pkgs.libXext
    pkgs.libXi
  ];
in pkgs.mkShell {
  hardeningDisable = [ "fortify" "fortify3" ];
  packages = [
    pkgs.gcc
    pkgs.binutils
    mingw.buildPackages.gcc
    mingw.buildPackages.binutils
    pkgs.gnumake
    pkgs.patchelf
    (pkgs._7zz or pkgs.p7zip)
    pkgs.cmake
    pkgs.ninja
    pkgs.pkg-config
    pkgs.vulkan-headers
    pkgs.vulkan-loader
    pkgs.vulkan-validation-layers
    pkgs.vulkan-tools
    pkgs.glslang
    pkgs.sdl3
    pkgs.glm
    pkgs.git
    pkgs.gh
    (pkgs.python3.withPackages (ps: with ps; [

    ]))
  ];
  shellHook = ''
    export VULKAN_HEADERS="${pkgs.vulkan-headers}/include"
    export SDL3_PREFIX_WIN="${sdl3-mingw}/x86_64-w64-mingw32"
    export SDL3_INCLUDE_LINUX="${pkgs.sdl3.dev}/include"
    export SDL3_LIB_LINUX="${pkgs.sdl3}/lib"
    export VOLK_PREFIX="${volk}"
    export MCFGTHREAD_PREFIX="${mcfgthread}"
    export GLM_PREFIX="${pkgs.glm}"

    export LD_LIBRARY_PATH="${runtimeLibs}:$LD_LIBRARY_PATH"
    export VK_LAYER_PATH="${pkgs.vulkan-validation-layers}/share/vulkan/explicit_layer.d"
    export PROJECT_DIR="${projectDir}"

    # Specs file that statically links mcfgthread for the Windows build
    export MINGW_SPECS_FILE=$(mktemp)
    x86_64-w64-mingw32-g++ -dumpspecs \
      | sed 's/-lmcfgthread/-Bstatic -lmcfgthread -Bdynamic/' > "$MINGW_SPECS_FILE"

    # Usage: build <win|linux> [--release]
    #        build release            (builds both targets into release/ and archives them)
    # Output name defaults to the current directory name; override with NAME=foo build ...
    function build() {
      local target="$1"
      local mode="debug"

      if [[ -z "$target" ]]; then
        echo "usage: build <win|linux> [--release] | build release" >&2
        return 1
      fi

      if [[ "$target" == "release" ]]; then
        package_release
        return
      fi
      shift

      while [[ $# -gt 0 ]]; do
        case "$1" in
          --release) mode="release" ;;
          *) echo "unknown option: $1" >&2; echo "usage: build <win|linux> [--release] | build release" >&2; return 1 ;;
        esac
        shift
      done

      case "$target" in
        win|linux) ;;
        *) echo "unknown target: $target (expected win, linux or release)" >&2; return 1 ;;
      esac

      mkdir -p "$PROJECT_DIR/bin"
      make -C "$PROJECT_DIR" -j"$(nproc)" TARGET="$target" MODE="$mode"
    }
    export -f build

    function compile_shaders() {
      mkdir -p "$PROJECT_DIR/bin/shaders"
      rm -f "$PROJECT_DIR"/bin/shaders/*
      for shader in "$PROJECT_DIR"/shaders/*; do
        if [ -f "$shader" ]; then
          filename=$(basename "$shader")
          ext=''${filename##*.}
          glslang -V --target-env vulkan1.2 "$shader" -o "$PROJECT_DIR/bin/shaders/$ext.spv"
        fi
      done
    }
    export -f compile_shaders

    function move_assets() {
      mkdir -p "$PROJECT_DIR/bin/textures"
      for texture in "$PROJECT_DIR"/textures/*; do
        if [ -f "$texture" ]; then
          filename=$(basename "$texture")
          cp -f "$texture" "$PROJECT_DIR/bin/textures/$filename"
        fi
      done
      cp -f "$SDL3_PREFIX_WIN/bin/SDL3.dll" "$PROJECT_DIR/bin/"
    }
    export -f move_assets

    # Builds release binaries for both platforms into release/<name>-<platform>/
    # and packs each into a .7z archive.
    function package_release() {
      local name="''${NAME:-$(basename "$PROJECT_DIR")}"
      local out="$PROJECT_DIR/release"
      local sz t dir

      sz=$(command -v 7zz || command -v 7z) || { echo "no 7-zip binary found" >&2; return 1; }

      rm -rf "$out"
      mkdir -p "$out"
      compile_shaders || return 1

      for t in linux win; do
        dir="$out/$name-$t"
        mkdir -p "$dir"
        make -C "$PROJECT_DIR" -j"$(nproc)" TARGET="$t" MODE=release OUTDIR="$dir" || return 1
        cp -r "$PROJECT_DIR/bin/shaders" "$dir/shaders"
        cp -r "$PROJECT_DIR/textures" "$dir/textures"
      done

      # Windows: ship the SDL DLL
      cp -f "$SDL3_PREFIX_WIN/bin/SDL3.dll" "$out/$name-win/"

      # Linux: ship SDL3 and strip nix-store paths from the binaries
      dir="$out/$name-linux"
      cp -L "$SDL3_LIB_LINUX/libSDL3.so.0" "$dir/"
      chmod u+w "$dir/libSDL3.so.0"
      patchelf --set-interpreter /lib64/ld-linux-x86-64.so.2 --set-rpath '$ORIGIN' "$dir/$name"
      patchelf --set-rpath '$ORIGIN' "$dir/libSDL3.so.0"

      # Launcher that makes sure the binary is executable and runs from its own folder
      cat > "$dir/run.sh" << 'LAUNCHER'
#!/bin/sh
cd "$(dirname "$0")" || exit 1
chmod +x ./renderer 2>/dev/null
exec ./renderer "$@"
LAUNCHER
      sed -i "s/\.\/renderer/.\/$name/g" "$dir/run.sh"
      chmod +x "$dir/run.sh"

      sed "s|@NAME@|$name|g" "$PROJECT_DIR/release-shell.nix" > "$dir/shell.nix"

      (cd "$out" && for t in linux win; do
        "$sz" a -t7z -mx=9 -bso0 -bsp0 "$name-$t.7z" "$name-$t"
      done)

      echo "release packages written to $out"
    }
    export -f package_release

    cat > "$PROJECT_DIR/compile_flags.txt" << EOF
-DGLM_ENABLE_EXPERIMENTAL
-I${pkgs.sdl3.dev}/include
-I$GLM_PREFIX/include
-I$VOLK_PREFIX
-I$VULKAN_HEADERS
-std=c++23
-isystem${libstdcxxInc}
-isystem${libstdcxxInc}/x86_64-unknown-linux-gnu
EOF

    cat > "$PROJECT_DIR/.clangd" << EOF
Diagnostics:
  UnusedIncludes: None
  MissingIncludes: None
EOF

    #rm -rf ~/.cache/clangd

    echo "Usage: build <win|linux> [--release] | build release"
    echo "compile_flags.txt written"
  '';
}
