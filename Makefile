SHELL := /bin/bash

PACKAGE ?= org-stack
# Default XRD_DIR for legacy single-API targets; multi-API targets derive per-example.
XRD_DIR := apis/organizations
COMPOSITION := $(XRD_DIR)/composition.yaml
DEFINITION := $(XRD_DIR)/definition.yaml
EXAMPLE_DEFAULT := examples/organizations/standard.yaml
RENDER_TESTS := $(wildcard tests/test-*)
E2E_TESTS := $(wildcard tests/e2etest-*)

# Multi-API support: examples/<apiplural>/<example>.yaml maps to apis/<apiplural>/.
api-dir = apis/$(word 2,$(subst /, ,$(1)))

clean:
	rm -rf _output
	rm -rf .up
	rm -f apis/*/configuration.yaml

build:
	up project build

# Examples list - mirrors GitHub Actions workflow
# Format: example_path::observed_resources_path (observed_resources_path is optional)
# api_path is derived from example_path via the api-dir macro (examples/<x>/... → apis/<x>/).
EXAMPLES := \
    examples/organizations/standard.yaml:: \
    examples/teams/platform.yaml:: \
    examples/teams/platform-sre.yaml:: \
    examples/users/active.yaml:: \
    examples/users/aws-only.yaml:: \
    examples/users/offboarded.yaml::

# Render serially: up updates shared project metadata/schema caches during build.
render\:all:
	@set -e; \
	for entry in $(EXAMPLES); do \
		example=$${entry%%::*}; observed=$${entry#*::}; \
		api_dir=$$(echo "$$example" | awk -F/ '{print "apis/" $$2}'); \
		echo "Rendering $$example"; \
		if [ -n "$$observed" ]; then \
			up composition render --xrd=$$api_dir/definition.yaml $$api_dir/composition.yaml $$example --observed-resources=$$observed; \
		else \
			up composition render --xrd=$$api_dir/definition.yaml $$api_dir/composition.yaml $$example; \
		fi; \
	done

.PHONY: generate-configuration
generate-configuration:
	@set -euo pipefail; \
	for api_dir in apis/organizations apis/teams apis/users; do \
		hops validate generate-configuration --path . --api-path $$api_dir --no-gitignore-update; \
	done

validate\:all: generate-configuration
	@set -e -o pipefail; \
	for entry in $(EXAMPLES); do \
		example=$${entry%%::*}; observed=$${entry#*::}; \
		api_dir=$$(echo "$$example" | awk -F/ '{print "apis/" $$2}'); \
		echo "Validating $$example"; \
		if [ -n "$$observed" ]; then \
			up composition render --xrd=$$api_dir/definition.yaml $$api_dir/composition.yaml $$example --observed-resources=$$observed --include-full-xr --quiet; \
		else \
			up composition render --xrd=$$api_dir/definition.yaml $$api_dir/composition.yaml $$example --include-full-xr --quiet; \
		fi | crossplane resource validate apis --error-on-missing-schemas -; \
	done

.PHONY: clean build test e2e publish render validate
render: ; @$(MAKE) 'render:all'
validate: ; @$(MAKE) 'validate:all'

render\:%:
	@example="examples/organizations/$*.yaml"; \
	up composition render --xrd=$(DEFINITION) $(COMPOSITION) $$example

validate\:%: generate-configuration
	@set -e -o pipefail; example="examples/organizations/$*.yaml"; \
	up composition render --xrd=$(DEFINITION) $(COMPOSITION) $$example \
		--include-full-xr --quiet | \
		crossplane resource validate apis --error-on-missing-schemas -

test:
	up test run $(RENDER_TESTS)

e2e:
	up test run $(E2E_TESTS) --e2e

publish:
	@if [ -z "$(tag)" ]; then echo "Error: tag is not set. Usage: make publish tag=<version>"; exit 1; fi
	up project build --push --tag $(tag)
