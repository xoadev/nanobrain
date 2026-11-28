# nanobrain — task runner, the same on a laptop and in CI. `make check` is what checks.yaml runs.
REGISTRY := ghcr.io/xoadev/nanobrain
IMAGES ?= $(notdir $(wildcard images/*))
# The image the image-* targets work on, one at a time; `make test` runs every one of IMAGES.
IMAGE_NAME ?= $(firstword $(IMAGES))
# What a pull request is compared with: CI checks out the merge commit, whose first parent is main.
BASE ?= origin/main

# xoadev/xoa-base at the commit the workflows call, which Dependabot moves: make reads it from them,
# fetches it into .xoa-base/ when it is missing or at another commit, and git checks it.
XOA_BASE := $(sort $(shell sed -n 's|.*xoadev/xoa-base/\.github/[^@]*@\([0-9a-f]\{40\}\).*|\1|p' .github/workflows/*.y*ml))
$(if $(XOA_BASE),,$(error no workflow calls xoa-base yet: add the one its README shows first))
$(if $(filter 1,$(words $(XOA_BASE))),,$(error the workflows call xoa-base at $(XOA_BASE): one commit, in every uses: line))
# The images are the Jetson's, arm64 only. Each one's check is its check.py, inside it, under a deployment's
# restrictions: what every transcription runs before reaching CUDA. Its default command is not started: it needs the
# Jetson's GPU and downloads its model.
IMAGE := $(REGISTRY)/$(IMAGE_NAME):check
IMAGE_DOCKERFILE := images/$(IMAGE_NAME)/Dockerfile
IMAGE_CONTEXT := images/$(IMAGE_NAME)
IMAGE_CHECK = $$IMAGE_RUN -i --entrypoint /opt/venv/bin/python3 "$$IMAGE" - < images/$(IMAGE_NAME)/check.py
IMAGE_STOP := 0
PLATFORMS := linux/arm64
# A pointer to AGENTS.md, not a document.
MD_OPTIONS := --config 'per-file-ignores = { "CLAUDE.md" = ["MD041"] }'
include .xoa-base/$(XOA_BASE)/base.mk
include $(foreach linter,markdown yaml shell actions typos editorconfig python,.xoa-base/$(XOA_BASE)/lint/$(linter).mk)
include .xoa-base/$(XOA_BASE)/container/image.mk
.xoa-base/$(XOA_BASE)/%: .xoa-base/$(XOA_BASE)/.fetched ;
.xoa-base/$(XOA_BASE)/.fetched:
	@rm -rf .xoa-base && git init -q $(@D)
	@git -C $(@D) fetch -q --depth 1 https://github.com/xoadev/xoa-base $(XOA_BASE)
	@git -C $(@D) checkout -q FETCH_HEAD && touch $@

.PHONY: check lint format test release-image release changed-images

check: lint test ## Everything checks.yaml runs (`make -k check` to see every failure at once)

lint: md-lint yaml-lint shell-lint actions-lint typos-lint editorconfig-lint python-lint ## xoa-base's linters
	@for name in $(IMAGES); do $(MAKE) --no-print-directory image-lint IMAGE_NAME=$$name || exit 1; done

format: md-format yaml-format shell-format python-format ## Apply every layout and ruff's safe fixes

test: ## Build every image of IMAGES (or IMAGES="a b") and run its check.py inside it. Needs Docker, arm64
	@for name in $(IMAGES); do $(MAKE) --no-print-directory image-check IMAGE_NAME=$$name || exit 1; done

release-image: ## What a release publishes for IMAGE_NAME: checked, then as release/image.tar (VERSION=X.Y.Z)
	@$(MAKE) --no-print-directory image-check
	@mkdir -p release
	@$(MAKE) --no-print-directory image-oci OCI=release/image.tar
	@printf '`%s:%s`, for the Jetson (arm64). `gh attestation verify oci://%s:%s --repo xoadev/nanobrain` says it was built by this repository.\n' \
	  "$(RELEASE_IMAGE)" "$(VERSION)" "$(RELEASE_IMAGE)" "$(VERSION)" > release/notes.md

release: ## Run the release workflow on main: every image with a draft, or IMAGE=<name>. Needs gh
	gh workflow run release.yaml --ref main -f image="$(IMAGE)"

changed-images: ## The images whose folder differs from BASE, one per line
	@git diff --name-only $(BASE)...HEAD -- images/ | cut -d/ -f2 | sort -u | while read -r image; do \
	  [ -d "images/$$image" ] && echo "$$image"; done; true
