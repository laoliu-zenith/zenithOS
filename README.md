# ZenithOS

A minimal Linux distribution whose userspace is written almost entirely in
pure Go: init/supervisor, shell, package tool, archive helpers and a modern
Wayland desktop. No cgo is required for the Go components; they cross-compile
cleanly between arm64 and x86_64.

## Components (git submodules)

| Path | Repository | Role |
| --- | --- | --- |
| `sparkd` | `laoliu-zenith/sparkd` | First userspace process: mounts filesystems, supervises services, boots Gone Desktop, drops into `gosh`. |
| `gosh` | `laoliu-zenith/gosh` | Interactive shell. |
| `toge` | `laoliu-zenith/toge` | Package download/extract/install tool. |
| `archive` | `laoliu-zenith/archive` | Archive helper library used by `toge`. |
| `gone-desktop` | `laoliu-zenith/gone-desktop` | Wayland desktop environment (session, shell, settings, installers). |
| `gone-desktop/lumen` | `laoliu-zenith/lumen` | Compositor library: Wayland protocol, DRM/fbdev/memory renderers, evdev input. |

`lumen` is a submodule of `gone-desktop`, so a recursive clone is required.

```sh
git clone --recurse-submodules git@github.com:laoliu-zenith/zenithOS.git
cd zenithOS
git submodule update --init --recursive
```

## Linux source location

The kernel tree is **not** stored in this repository. It lives separately:

- **Local working copy:** `/home/laoliu/linux` (branch `master`, HEAD `6fba33122`, shallow/grafted)
- **Upstream:** `git@github.com:torvalds/linux.git` — https://github.com/torvalds/linux

Buildroot is a **git submodule** pinned to tag `2026.08.1`:

- **Submodule path:** `buildroot/` — https://github.com/buildroot/buildroot.git
- **Local customized tree:** `/home/laoliu/buildroot-2026.08.1` (pass it with `BUILDROOT=` to override)

The pinned submodule means a recursive clone always builds against the same
Buildroot commit. The Buildroot configuration overlays the root filesystem at
`/home/laoliu/sysoverlay`; the build step below fills that directory with the
Go binaries and the sparkd unit.

## Building

Requirements: Go 1.27.1 or newer, a configured Buildroot tree, and the kernel
source tree above.

```sh
# Build userspace binaries into ./sysoverlay and install the boot unit
make build GOARCH=arm64

# Use the machine-local overlay / Buildroot tree
make build PREFIX=/home/laoliu/sysoverlay BUILDROOT=/home/laoliu/buildroot-2026.08.1

# Rebuild the whole image (userspace + Buildroot)
make all PREFIX=/home/laoliu/sysoverlay BUILDROOT=/home/laoliu/buildroot-2026.08.1

# Run all Go tests
make test
```

Buildroot-specific entries:

```sh
make buildroot-init            # fetch the pinned Buildroot submodule
make buildroot-defconfig       # apply configs/zenithos_defconfig
make buildroot-menuconfig      # interactive configuration
make buildroot-savedefconfig   # save current config as zenithos_defconfig
make buildroot                 # build the rootfs
```

Override the defconfig name with `DEFCONFIG=name_defconfig`. `GOARCH` defaults
to `arm64`; override with `GOARCH=amd64` for x86_64.

## Output layout

```
sysoverlay/
├── bin/
│   ├── sparkd
│   ├── gosh
│   ├── toge
│   └── gone-desktop
└── etc/sparkd/
    └── gone-desktop.service
```

## Boot flow

1. Kernel boots with `/home/laoliu/linux` as the source tree.
2. `sparkd` mounts `/proc`, `/sys`, `/dev`, `/tmp`, starts enabled services.
3. `sparkd` auto-loads `gone-desktop` (or reads `/etc/sparkd/gone-desktop.service`), then starts `gosh` on the console.
4. Gone Desktop connects to the Wayland socket, chooses DRM/KMS → fbdev → in-memory rendering, and starts the shell.

See `gone-desktop/README.md` for desktop configuration and keyboard shortcuts.
