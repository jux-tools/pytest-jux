# Makefile for pytest-jux development
#
# Every command runs through `uv run`, so the locked tool versions are used
# whether or not the virtual environment is activated. The checks are the
# ones the git hooks and CI run.

.PHONY: help install install-dev test test-security test-cov lint format type-check quality security-scan security-test security-full clean dev

# Default target
help:
	@echo "pytest-jux development commands:"
	@echo ""
	@echo "Setup:"
	@echo "  make install         Install the package"
	@echo "  make install-dev     Install with dev dependencies, and the git hooks"
	@echo ""
	@echo "Testing:"
	@echo "  make test            Run all tests"
	@echo "  make test-security   Run security tests only"
	@echo "  make test-cov        Run tests with coverage"
	@echo ""
	@echo "Code Quality:"
	@echo "  make lint            Run ruff linter"
	@echo "  make format          Format code with ruff"
	@echo "  make type-check      Run ty type checking"
	@echo "  make quality         Run every git hook on all files, as CI does"
	@echo ""
	@echo "Security:"
	@echo "  make security-scan   Audit dependencies and run ruff's security rules"
	@echo "  make security-test   Run security test suite with coverage"
	@echo "  make security-full   Run both"
	@echo ""
	@echo "Cleanup:"
	@echo "  make clean           Remove build artifacts and caches"

# Installation
install:
	uv sync --locked

install-dev:
	uv sync --locked --extra dev --extra security
	uv run prek install --hook-type pre-commit --hook-type pre-push
	git config hook.push-refs.event pre-push
	git config hook.push-refs.command scripts/check-push-refs.sh

# Testing
# The 85% coverage minimum in pyproject.toml applies to the whole suite, not to
# the security tests alone
test:
	uv run pytest

test-security:
	uv run pytest tests/security/ -v --tb=short --no-cov

test-cov:
	uv run pytest --cov=pytest_jux --cov-report=term-missing --cov-report=html

# Code Quality
lint:
	uv run ruff check .

format:
	uv run ruff format .

type-check:
	uv run ty check pytest_jux

quality:
	uv run prek run --all-files
	uv run prek run --all-files --hook-stage pre-push
	@echo "✓ All quality checks passed"

# Security
security-scan:
	@echo "=== pip-audit ==="
	scripts/audit-dependencies.sh
	@echo "=== Ruff Security Rules ==="
	uv run ruff check --select S pytest_jux/

security-test:
	uv run pytest tests/security/ -v --tb=short --cov=pytest_jux --cov-report=term-missing \
		--cov-fail-under=0

security-full: security-scan security-test
	@echo "✓ Full security validation complete"

# Cleanup
clean:
	rm -rf build/ dist/ *.egg-info
	rm -rf .pytest_cache/ .ruff_cache/ .rumdl_cache/ htmlcov/ .coverage
	find . -path ./.venv -prune -o -type d -name __pycache__ -exec rm -rf {} + 2>/dev/null || true
	find . -path ./.venv -prune -o -type f -name "*.py[co]" -delete

# Development workflow
dev: install-dev format lint type-check test
	@echo "✓ Development environment ready"
