# Workspace MCP for Antigravity (agy): setup scripts and the google-workspace-mcp plugin.

.PHONY: all help install lint validate check probe status test clean

all: help

help:
	@echo "make install   install the google-workspace-mcp plugin into Antigravity from this checkout"
	@echo "make lint      shellcheck on every .sh"
	@echo "make validate  agy plugin validate --strict on plugin/"
	@echo "make check     lint and validate"
	@echo "make probe     list each server's version, tools and scopes (network, no credentials)"
	@echo "make status    show registration, expiry and live Google token acceptance (--verify)"
	@echo "make test      one read-only call per server (network, needs signed-in servers)"
	@echo "make clean     remove Python caches"

install: validate
	-agy plugin uninstall google-workspace-mcp
	agy plugin install $(CURDIR)/plugin

lint:
	find . -name '*.sh' -not -path './.git/*' -print0 | xargs -0 shellcheck -S warning
	@echo "lint OK"

validate:
	agy plugin validate --strict plugin

check: lint validate

# probe, status and test reach Google, so they stay out of check.
probe:
	./mcp_probe.sh

status:
	./mcp_status.sh --verify

test:
	./mcp_test.sh

clean:
	find . -type d -name __pycache__ -prune -exec rm -rf {} +
