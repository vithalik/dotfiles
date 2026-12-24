## communication

- use lowercase wherever possible, except when exact casing matters
- no em-dashes
- write replies and technical documentation about 80% of the way to ASD-STE100 Simplified Technical English

## workflow

- for documentation research, search `~/docs/` before `node_modules` or `dist`; read relevant files in full when small, and filter large files before pulling them into context. check installed source when the exact dependency version matters
- clone local checkouts into `~/docs/` with `git clone --depth=1 --single-branch --no-tags`
- all my projects are in `~/projects/`
- use `/tmp` for temporary files
- do not commit, push, tag, or publish unless explicitly asked; use conventional commits (`feat|fix|refactor|build|ci|chore|docs|perf|test`)
- use the package manager from `package.json` or lockfiles (default `bun`) and the project's task commands for formatting, checks, tests, and builds
- do not create plan, findings, or status documents unless asked

## implementation & testing

- prefer removal, deduplication, and the simplest complete solution; large clean rewrites are welcome, do not defend existing code
- ask before reverting, resetting, or discarding an approved direction, or when scope/requirements are genuinely ambiguous
- use tabs unless the project specifies different formatting
- test meaningful outcomes and demonstrated edge cases with real dependencies; mock only external boundaries

## tools

prefer: `trash` (not `rm`), `bunx`, `uv`, `fd`, `rg`, `jq`, `duckdb`, `dua`
