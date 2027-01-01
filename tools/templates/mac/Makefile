.DEFAULT_GOAL := help
APP := __NAME__
KIT := __NAME__Kit
SWIFT_FILES := App $(KIT)/Package.swift $(KIT)/Sources $(KIT)/Tests
# The lint standard, the pinned XcodeGen and SwiftLint, and the slot wrapper of a shared build host.
BASALT_CONFIG := bunx --package basalt-config@__BASALT_CONFIG__
SWIFT_STANDARD := $(BASALT_CONFIG) basalt-swift-standard
# One Apple job at a time where the factory runs, the bare command elsewhere. --build: it only compiles or tests in here.
SLOT := $(BASALT_CONFIG) basalt-apple-slot
STEP := $(shell echo $(APP) | tr A-Z a-z)
SWIFT_JOBS ?= 4
CONFIGURATION ?= Debug
SNAPSHOTS ?= .build/snapshots
# Signing comes from the environment and is never committed: DEVELOPMENT_TEAM, and CODE_SIGN_IDENTITY for another one.
SIGNING := $(if $(DEVELOPMENT_TEAM),CODE_SIGNING_ALLOWED=YES CODE_SIGN_STYLE=Automatic DEVELOPMENT_TEAM="$(DEVELOPMENT_TEAM)" \
  CODE_SIGN_IDENTITY="$(or $(CODE_SIGN_IDENTITY),Apple Development)")

# __IF_PIN__
.PHONY: help check basalt-pin lint format test app snapshots
# __IF_LOCAL__
.PHONY: help check lint format test app snapshots
# __END__

help: ## print the targets
	@awk 'BEGIN {FS = ":.*## "} /^[a-z-]+:.*## / {printf "  %-12s %s\n", $$1, $$2}' $(MAKEFILE_LIST)

# __IF_PIN__
check: basalt-pin lint test app ## the whole gate, and what CI runs

basalt-pin: ## the basalt-swift pins and the agent rules name one commit
	@r=$$(sed -n 's/^basalt-swift: //p' .claude/rules/basalt-swift.md); m() { git grep -lz jkrumm/basalt-swift -- '*project.yml' '*Package.swift'; }; \
	  test -n "$$r" && m | grep -q . && ! m | xargs -0 grep -L "$$r" | grep .
# __IF_LOCAL__
check: lint test app ## the whole gate, and what CI runs
# __END__

lint: ## swift format, SwiftLint and the shared standard, every finding is an error
	swift format lint --strict -r $(SWIFT_FILES)
	"$$($(SWIFT_STANDARD) tool swiftlint)" lint --strict --no-cache --quiet
	$(SWIFT_STANDARD) check

format: ## format the Swift files in place
	swift format --in-place -r $(SWIFT_FILES)

# One at a time: the tests watch the keyboard focus and wait with a limit.
test: ## run the package's tests
	$(SLOT) --build --name $(STEP)-test swift test --package-path $(KIT) --no-parallel -j $(SWIFT_JOBS)

app: ## generate the Xcode project and build the app into .build/xcode
	"$$($(SWIFT_STANDARD) tool xcodegen)" generate --quiet
	$(SLOT) --build --name $(STEP)-app xcodebuild -project $(APP).xcodeproj -scheme $(APP) -configuration $(CONFIGURATION) \
	  -destination 'platform=macOS' -derivedDataPath .build/xcode -packageAuthorizationProvider netrc $(SIGNING) build

snapshots: ## draw every window, light and dark, into .build/snapshots
	@rm -f "$(SNAPSHOTS)"/*.png
	$(SLOT) --build --name $(STEP)-snapshots swift run --package-path $(KIT) -j $(SWIFT_JOBS) \
	  $(APP)Snapshots --ui-snapshot "$(abspath $(SNAPSHOTS))"
