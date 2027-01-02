.DEFAULT_GOAL := help
SWIFT_FILES := Package.swift Sources Tests
# basalt-config's lint base, its check and the pinned SwiftLint.
SWIFT_STANDARD := bun tools/node_modules/basalt-config/src/swift/cli.ts
# SwiftPM starts one compiler per core, about 0.5 GiB each; three keep a cold build under 2 GiB on a shared host.
SWIFT_JOBS ?= 3
# The consumer app builds this package from source as well: three xcodebuild jobs peak over this step's 2048 MiB budget on the mini (measured cold, 2.0-2.3 GiB), two stay under (1.4-1.9 GiB).
CONSUMER_JOBS ?= 2
# Package.swift makes warnings errors only under this variable: a dependent app's build must not set it.
STRICT := BASALT_STRICT=1

# On a host with the factory a heavy step waits for one of its slots (--mac: it needs macOS); elsewhere it runs bare.
slot = $(if $(shell command -v factory 2>/dev/null),factory slot run --mac --name "basalt-swift $(1)" --,)

.PHONY: help check install drift check-tools check-web web-build web-install lint build build-ios test consumer-check starter-check tokens format

help: ## print the targets
	@awk 'BEGIN {FS = ":.*## "} /^[a-z-]+:.*## / {printf "  %-12s %s\n", $$1, $$2}' $(MAKEFILE_LIST)

check: drift check-tools check-web lint build build-ios test ## the whole gate, and what CI runs

install:
	cd tools && bun install --frozen-lockfile

drift: install ## the committed export is the pinned basalt-ui's, and the Swift tokens are what it builds
	cd tools && bun run export --check
	cd tools && bun build.ts --check

check-tools: install ## types and tests of the token generator
	cd tools && bun check --no-script && bun test

web-install:
	cd web && bun install --frozen-lockfile

check-web: web-install ## the chart page: types, tests, and the committed build is what web/ builds, in budget
	cd web && bun check --no-script && bun test
	cd web && bun scripts/build.ts --check

web-build: web-install ## build the chart page into Sources/BasaltUI/Resources/Chart
	cd web && bun scripts/build.ts

lint: install ## swift format, SwiftLint and the shared standard, every finding is an error
	swift format lint --strict -r $(SWIFT_FILES)
	"$$($(SWIFT_STANDARD) tool swiftlint)" lint --strict --no-cache --quiet
	$(SWIFT_STANDARD) check

build: ## compile for the Mac
	$(call slot,build) env $(STRICT) swift build -j $(SWIFT_JOBS)

# The tests run on the Mac, so this is the only step that compiles the UIKit side.
build-ios: ## compile for the iPhone simulator
	$(call slot,build-ios) env $(STRICT) swift build -j $(SWIFT_JOBS) --scratch-path .build/ios \
	  --triple arm64-apple-ios26.0-simulator --sdk "$$(xcrun --sdk iphonesimulator --show-sdk-path)"

# These watch frames, keyboard focus or a wait with a limit, or build a live window, so beside the other suites' windows they fail at random.
TIMED_TESTS := MotionProbeTests|FocusReturnsTests|GatedWriteTests|LatestWriteTests|LedgerTests|WindowCoordinatorTests|VisitsDoNotGrowTests|AccessibilityWalkTests|WebIslandScrollTests|ChartViewTests|WebIslandTests|DocumentFindTests|MacTooltipPanelTests

# The factory reads the results from FACTORY_JUNIT_DIR, which it sets for the step.
test: ## run the Swift tests on the Mac
	$(call slot,test) env $(STRICT) sh -c 'swift test --parallel -j $(SWIFT_JOBS) --skip "$(TIMED_TESTS)" \
	  $${FACTORY_JUNIT_DIR:+--xunit-output "$$FACTORY_JUNIT_DIR/test.xml"} \
	  && swift test --no-parallel -j $(SWIFT_JOBS) --filter "$(TIMED_TESTS)" \
	  $${FACTORY_JUNIT_DIR:+--xunit-output "$$FACTORY_JUNIT_DIR/test-timed.xml"}'

# The only build that sees the package as an app does. It builds all of it again, so CI runs it beside the starter.
consumer-check: ## build a small app that depends on this checkout, with xcodebuild
	$(call slot,consumer-check) env CONSUMER_JOBS=$(CONSUMER_JOBS) bun tools/consumer-check.ts

# It builds a whole second app, so it is no part of `check`; CI runs it when the starter or the package changed.
# PLATFORM=ios boots a simulator.
PLATFORM ?= mac
starter-check: install ## make the gallery app on this checkout (PLATFORM=mac or ios), run its gate and draw every component
	bun tools/starter-check.ts --$(PLATFORM)

tokens: install ## export the pinned basalt-ui's tokens again and rewrite the Swift file
	cd tools && bun run export
	cd tools && bun build.ts

format: ## format the Swift files in place
	swift format --in-place -r $(SWIFT_FILES)
