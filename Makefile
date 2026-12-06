# ZenithOS userspace build.
#
# Builds the Go userspace binaries into a rootfs overlay, installs the sparkd
# unit that boots Gone Desktop, and builds the rootfs with a pinned Buildroot
# submodule. All components are git submodules; clone with --recurse-submodules.

GOARCH    ?= arm64
GOPROXY   ?= https://goproxy.cn
PREFIX    ?= ./sysoverlay
BUILDROOT ?= ./buildroot
JOBS      ?= 6

ABS_PREFIX := $(abspath $(PREFIX))
DEFCONFIG  ?= zenithos_defconfig

.PHONY: all build buildroot buildroot-init buildroot-menuconfig \
        buildroot-savedefconfig buildroot-defconfig test clean help

all: build buildroot

## build: compile userspace binaries into PREFIX and install the desktop unit.
build:
	@mkdir -p $(ABS_PREFIX)/bin $(ABS_PREFIX)/etc/sparkd
	@cd sparkd && GOARCH=$(GOARCH) GOPROXY=$(GOPROXY) go build -o $(ABS_PREFIX)/bin/sparkd . && echo "  GOCC sparkd"
	@cd toge   && GOARCH=$(GOARCH) GOPROXY=$(GOPROXY) go build -o $(ABS_PREFIX)/bin/toge   . && echo "  GOCC toge"
	@cd gosh   && GOARCH=$(GOARCH) GOPROXY=$(GOPROXY) go build -o $(ABS_PREFIX)/bin/gosh   . && echo "  GOCC gosh"
	@cd gone-desktop && GOARCH=$(GOARCH) GOPROXY=$(GOPROXY) go build -o $(ABS_PREFIX)/bin/gone-desktop ./session/cmd/gone-desktop && echo "  GOCC gone-desktop"
	@cp sparkd/gone-desktop.service $(ABS_PREFIX)/etc/sparkd/gone-desktop.service && echo "  UNIT gone-desktop"

## buildroot-init: fetch the pinned Buildroot submodule (tag 2026.08.1).
buildroot-init:
	@git submodule update --init --recursive buildroot && echo "  BUILDROOT $(BUILDROOT)"

## buildroot-defconfig: apply configs/$(DEFCONFIG) from the Buildroot tree.
buildroot-defconfig: buildroot-init
	@$(MAKE) -C $(BUILDROOT) $(DEFCONFIG)

## buildroot-menuconfig: edit the Buildroot configuration interactively.
buildroot-menuconfig: buildroot-init
	@$(MAKE) -C $(BUILDROOT) menuconfig

## buildroot-savedefconfig: save the current Buildroot config as a defconfig.
buildroot-savedefconfig: buildroot-init
	@$(MAKE) -C $(BUILDROOT) savedefconfig && cp $(BUILDROOT)/defconfig $(BUILDROOT)/configs/$(DEFCONFIG)

## buildroot: build the rootfs with Buildroot (uses the pinned submodule by default).
buildroot: buildroot-init
	@$(MAKE) -C $(BUILDROOT) -j$(JOBS)

## test: run all Go tests in the workspace.
test:
	@go test ./sparkd/... ./gosh/... ./toge/... ./archive/... ./gone-desktop/... ./gone-desktop/lumen/...

## clean: remove build artefacts from the overlay.
clean:
	@rm -f $(ABS_PREFIX)/bin/sparkd $(ABS_PREFIX)/bin/toge $(ABS_PREFIX)/bin/gosh \
		$(ABS_PREFIX)/bin/gone-desktop $(ABS_PREFIX)/etc/sparkd/gone-desktop.service

help:
	@grep -E '^## ' Makefile | sed 's/^## /  /'
