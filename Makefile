TARGET ?= linux
MODE   ?= debug
OUTDIR ?= bin
NAME   ?= $(notdir $(or $(PROJECT_DIR),$(CURDIR)))

ifeq ($(MODE),release)
  OPT := -O3 -DNDEBUG
else
  OPT := -O0 -g
endif

COMMON := -std=c++23 $(OPT) \
  -DVK_NO_PROTOTYPES -DGLM_FORCE_RADIANS \
  -DGLM_FORCE_DEPTH_ZERO_TO_ONE -DGLM_ENABLE_EXPERIMENTAL \
  -I$(VULKAN_HEADERS) -I$(VOLK_PREFIX) -I$(GLM_PREFIX)/include

ifeq ($(TARGET),win)
  CXX      := x86_64-w64-mingw32-g++
  CXXFLAGS := $(COMMON) -DVK_USE_PLATFORM_WIN32_KHR -I$(SDL3_PREFIX_WIN)/include
  LDFLAGS  := -specs=$(MINGW_SPECS_FILE) \
              -L$(SDL3_PREFIX_WIN)/lib -L$(MCFGTHREAD_PREFIX)/lib \
              -lSDL3.dll -static-libgcc -static-libstdc++
  ifeq ($(MODE),release)
    LDFLAGS += -s
  endif
  OUT      := $(OUTDIR)/$(NAME).exe
else
  CXX      := g++
  CXXFLAGS := $(COMMON) -I$(SDL3_INCLUDE_LINUX)
  ifeq ($(MODE),release)
    LDFLAGS := -L$(SDL3_LIB_LINUX) -lSDL3 \
               -static-libstdc++ -static-libgcc -s -Wl,-rpath,'$$ORIGIN'
  else
    LDFLAGS := -L$(SDL3_LIB_LINUX) -lSDL3 -Wl,-rpath,$(SDL3_LIB_LINUX)
  endif
  OUT      := $(OUTDIR)/$(NAME)
endif

# Separate object dirs per target/mode so changing flags never mixes stale objects
BUILD := build/$(TARGET)-$(MODE)
SRC   := $(shell find src -name '*.cpp')
OBJ   := $(SRC:src/%.cpp=$(BUILD)/%.o)

$(OUT): $(OBJ)
	@mkdir -p $(dir $@)
	$(CXX) $^ -o $@ $(LDFLAGS)

$(BUILD)/%.o: src/%.cpp
	@mkdir -p $(dir $@)
	$(CXX) $(CXXFLAGS) -MMD -MP -c $< -o $@

# Header dependency files written by -MMD, so editing a header rebuilds only its users
-include $(OBJ:.o=.d)

.PHONY: clean
clean:
	rm -rf build
