# Contributing to Watermelon 🍉

Thank you for your interest in contributing to Watermelon!

## Development Setup

1. **Prerequisites**: macOS 26+ with Xcode 26+ installed
2. **Clone**: `git clone https://github.com/Sam-0701/watermelon.git`
3. **Build**: `swift build`
4. **Test**: `swift test`

## Branching Strategy

We use **trunk-based development** with short-lived feature branches:

- `main` — always releasable
- `feat/<name>` — new features (e.g., `feat/converter-core`)
- `fix/<name>` — bug fixes
- `docs/<name>` — documentation only

## Pull Request Process

1. Create a feature branch from `main`
2. Write tests alongside your code (shift-left)
3. Ensure `swift build` and `swift test` pass locally
4. Open a PR against `main`
5. Self-review against this checklist:
   - [ ] Code builds without warnings
   - [ ] Unit tests pass
   - [ ] New code has corresponding tests
   - [ ] No hardcoded paths or credentials
   - [ ] No network calls added (privacy requirement)
   - [ ] Documentation updated if needed

## Code Style

- Follow Swift API Design Guidelines
- Use `///` doc comments on public APIs
- Keep functions focused and testable
- Prefer `struct` over `class` where possible

## Reporting Issues

Use GitHub Issues with these labels:
- `bug` — something broken
- `enhancement` — feature request
- `documentation` — docs improvement
- `security` — security concern (please use private reporting for sensitive issues)

## License

By contributing, you agree that your contributions will be licensed under the MIT License.
