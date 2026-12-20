# Contributing to BrutJS

Thanks for helping make BrutJS better! 🧡

## Ground rules
- Keep it a **single portable bash script** (`brutjs.sh`) — no extra runtime dependencies beyond bash, curl and python3.
- Code must pass `make lint` (shellcheck, warning level) and `make test`.
- Never commit real secrets, scan results or target data. Demo values must be obviously fake.
- BrutJS is for **authorized testing only**. We do not accept features aimed at exploiting or abusing found credentials.

## Workflow
1. Fork and create a branch: `git checkout -b feature/my-change`
2. Make your change and add/adjust a check in `tests/smoke_test.sh` when it affects behaviour
3. Run `make lint && make test`
4. Update `CHANGELOG.md` under an *Unreleased* heading
5. Open a pull request describing what and why

## Ideas welcome
New secret patterns (with a low false-positive rate), more output formats, better scoping, Windows/WSL notes, report UI improvements.

## Reporting bugs
Use the **Bug report** issue template. Include your OS, `brutjs --version`, the command you ran (remove sensitive targets) and the relevant output.
