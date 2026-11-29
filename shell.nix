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
    # Output name defaults to the current directory name; override with NAME=foo build ...
    function build() {
      local target="$1"
      local opt_flags="-O0 -g"
      local name="''${NAME:-$(basename "$PROJECT_DIR")}"

      if [[ -z "$target" ]]; then
        echo "usage: build <win|linux> [--release]" >&2
        return 1
      fi
      shift

      while [[ $# -gt 0 ]]; do
        case "$1" in
          --release) opt_flags="-O3 -DNDEBUG" ;;
          *) echo "unknown option: $1" >&2; echo "usage: build <win|linux> [--release]" >&2; return 1 ;;
        esac
        shift
      done

      mkdir -p "$PROJECT_DIR/bin"
      local sources=$(find "$PROJECT_DIR/src" -name '*.cpp')

      case "$target" in
        win)
          x86_64-w64-mingw32-g++ $sources -o "$PROJECT_DIR/bin/$name.exe" -std=c++23 \
            $opt_flags \
            -specs="$MINGW_SPECS_FILE" \
            -DVK_USE_PLATFORM_WIN32_KHR \
            -DVK_NO_PROTOTYPES \
            -DGLM_FORCE_RADIANS \
            -DGLM_FORCE_DEPTH_ZERO_TO_ONE \
            -DGLM_ENABLE_EXPERIMENTAL \
            -I$VULKAN_HEADERS \
            -I$SDL3_PREFIX_WIN/include \
            -I$VOLK_PREFIX \
            -I$GLM_PREFIX/include \
            -L$SDL3_PREFIX_WIN/lib \
            -L$MCFGTHREAD_PREFIX/lib \
            -lSDL3.dll \
            -static-libgcc -static-libstdc++
          ;;
        linux)
          g++ $sources -o "$PROJECT_DIR/bin/$name" -std=c++23 \
            $opt_flags \
            -DVK_NO_PROTOTYPES \
            -DGLM_FORCE_RADIANS \
            -DGLM_FORCE_DEPTH_ZERO_TO_ONE \
            -DGLM_ENABLE_EXPERIMENTAL \
            -I$VULKAN_HEADERS \
            -I$SDL3_INCLUDE_LINUX \
            -I$VOLK_PREFIX \
            -I$GLM_PREFIX/include \
            -L$SDL3_LIB_LINUX \
            -lSDL3 \
            -Wl,-rpath,$SDL3_LIB_LINUX
          ;;
        *)
          echo "unknown target: $target (expected win or linux)" >&2
          return 1
          ;;
      esac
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

    cat > "$PROJECT_DIR/compile_flags.txt" << EOF
-DGLM_ENABLE_EXPERIMENTAL \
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

    echo "Usage: build <win|linux> [--release]"
    echo "compile_flags.txt written"
  '';
}
