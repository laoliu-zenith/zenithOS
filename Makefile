# ZenithOS userspace build.
#
# Builds the Go userspace binaries into a rootfs overlay, installs the sparkd
# unit that boots Gone Desktop, and optionally triggers a Buildroot rebuild.
# All components are git submodules; clone with --recurse-submodules.

GOARCH    ?= arm64
GOPROXY   ?= https://goproxy.cn
PREFIX    ?= ./sysoverlay
BUILDROOT ?= ../buildroot
JOBS      ?= 6

ABS_PREFIX := $(abspath $(PREFIX))

.PHONY: all build buildroot test clean help

all: build buildroot

## build: compile userspace binaries into PREFIX and install the desktop unit.
build:
	@mkdir -p $(ABS_PREFIX)/bin $(ABS_PREFIX)/etc/sparkd
	@cd sparkd && GOARCH=$(GOARCH) GOPROXY=$(GOPROXY) go build -o $(ABS_PREFIX)/bin/sparkd . && echo "  GOCC sparkd"
	@cd toge   && GOARCH=$(GOARCH) GOPROXY=$(GOPROXY) go build -o $(ABS_PREFIX)/bin/toge   . && echo "  GOCC toge"
	@cd gosh   && GOARCH=$(GOARCH) GOPROXY=$(GOPROXY) go build -o $(ABS_PREFIX)/bin/gosh   . && echo "  GOCC gosh"
	@cd gone-desktop && GOARCH=$(GOARCH) GOPROXY=$(GOPROXY) go build -o $(ABS_PREFIX)/bin/gone-desktop ./session/cmd/gone-desktop && echo "  GOCC gone-desktop"
	@cp sparkd/gone-desktop.service $(ABS_PREFIX)/etc/sparkd/gone-desktop.service && echo "  UNIT gone-desktop"

## buildroot: rebuild the rootfs with BUILDROOT (requires a configured tree).
buildroot:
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
