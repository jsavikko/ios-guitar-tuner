# Guitar Tuner for iPhone

A tuner for stringed instruments. Each tuning gets its own swipeable page, and instruments with the same tuning share one. SwiftUI, iOS 17 or later, with pitch detection written in-house on Accelerate and no third-party code dependencies.

## AI disclosure

This project was generated with [Claude](https://www.anthropic.com/claude), Anthropic's AI model, using [Claude Code](https://claude.com/claude-code). The code, tests and documentation were written by Claude under the direction of the project owner. Commits made with Claude carry a `Co-Authored-By: Claude` line naming the model. See [NOTICE.md](NOTICE.md).

## Status

Not released. Accessibility conformance work and most checks on a real device are still open; see [docs/PLAN.md](docs/PLAN.md), [docs/ACCESSIBILITY.md](docs/ACCESSIBILITY.md) and [docs/RELEASE.md](docs/RELEASE.md).

## Build and test

Requires Xcode and [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```bash
swift test
```

```bash
xcodegen generate && xcodebuild -project GuitarTuner.xcodeproj -scheme GuitarTuner -destination 'generic/platform=iOS Simulator' build
```

`com.example.guitartuner` is a placeholder bundle id. To run on a device or upload to TestFlight, use your own bundle id and signing team.

## Documentation

- [docs/PLAN.md](docs/PLAN.md): scope, architecture and milestones
- [docs/DESIGN.md](docs/DESIGN.md): UI specification
- [docs/THIRD_PARTY.md](docs/THIRD_PARTY.md): third-party components and tools

## License

MIT, see [LICENSE](LICENSE).
