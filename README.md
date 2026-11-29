This is a little test project of mine using Vulkan. I'm following vulkan-tutorial.com currently, but I'm planning on extending this into a full engine for personal use.

To build:
```build <win|linux [--release]``` creates a debug build in PROJECT_DIR/bin
```build release``` builds a windows and a linux release in PROJECT_DIR/release and a zipped copy of each

To run the engine on NixOS; ```nix-shell --run run-engine```
