# Quality Configuration

The quality settings of pytest-jux, and where each check runs.

## Quality Checks by Stage

| Check | Pre-commit | Pre-push | CI | Notes |
|-------|------------|----------|----|-------|
| File hygiene | Yes | Yes | Yes | Whitespace, final newline, YAML/JSON/TOML syntax, merge markers, files over 1 MB, symlinks, case conflicts |
| Private keys (detect-private-key) | Yes | Yes | Yes | |
| Secrets in the staged changes (gitleaks) | Yes | - | - | Uses `GITLEAKS_CONFIG` if it is set |
| Secrets in the whole history (gitleaks) | - | Yes | Yes | Uses `.gitleaks.toml`; false positives in `.gitleaksignore` |
| Linting (ruff check) | Yes | - | Yes | Auto-fix |
| Formatting (ruff format) | Yes | - | Yes | Auto-fix; Python only, not the code blocks in Markdown |
| Markdown links and tables (rumdl) | Yes | - | Yes | Links within the repository only; rules in `[tool.rumdl]` |
| C4 model (Structurizr validate) | Yes | - | Yes | When a `.dsl` file changes; `scripts/check-c4.sh` needs Apple `container`, podman or docker |
| Type checking (ty) | - | Yes | Yes | Checks pytest_jux; with ruff's ANN rules |
| Known vulnerabilities (pip-audit) | - | Yes | Yes | All of `uv.lock`, through `scripts/audit-dependencies.sh` |
| Tests, except slow and integration | - | Yes | Yes | |
| All tests | - | - | Yes | On Python 3.11, 3.12 and 3.13 |
| Coverage of at least 85% | - | - | Yes | Fails the test job |

CI runs the hooks themselves, both stages, in the Code Quality job of
`.github/workflows/test.yml`, so a check added to `.pre-commit-config.yaml` also runs there.
`.github/workflows/security.yml` adds Trivy, and repeats pip-audit every week. Its ruff security
rules (`S`) report only, but the same rules are also part of linting here, where they block.

## Settings

| Setting | Value | Configured in |
|---------|-------|---------------|
| Line length | 88 | `pyproject.toml` `[tool.ruff]` |
| Lint rules | E, W, F, I, B, C4, UP, S, ANN | `pyproject.toml` `[tool.ruff.lint]` |
| Extra type rules | missing-type-argument, unsound-return, unused-ignore-comment | `pyproject.toml` `[tool.ty.rules]` |
| Minimum coverage | 85% | `pyproject.toml` `[tool.pytest.ini_options]` |

There is no separate coverage target for cryptographic code: signing and verification moved to
[py-juxlib](https://github.com/jux-tools/py-juxlib), and the modules here re-export or wrap them.

## Installing the Hooks

Once per clone:

```bash
prek install --hook-type pre-commit --hook-type pre-push
git config hook.push-refs.event pre-push
git config hook.push-refs.command scripts/check-push-refs.sh
```

The push guard lets only `main` and tags reach GitHub/GitLab. It is set in git's
configuration (git 2.54 or later) rather than in `.pre-commit-config.yaml` because prek
and pre-commit show a hook only the first ref of a push.
