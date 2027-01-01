.DEFAULT_GOAL := help
APP := __NAME__
KIT := __NAME__Kit
# __IF_MAC__
GATE := lint test app
SWIFT_FILES := App $(KIT)/Package.swift $(KIT)/Sources $(KIT)/Tests
# __IF_IOS__
GATE := lint test
SWIFT_FILES := App Tests $(KIT)/Package.swift $(KIT)/Sources $(KIT)/Tests
# __END__
# The lint standard, the pinned XcodeGen and SwiftLint, and the slot wrapper of a shared build host.
BASALT_CONFIG := bunx --package basalt-config@__BASALT_CONFIG__
SWIFT_STANDARD := $(BASALT_CONFIG) basalt-swift-standard
# One Apple job at a time where the factory runs, the bare command elsewhere. --build: it only compiles or tests in here.
SLOT := $(BASALT_CONFIG) basalt-apple-slot
STEP := $(shell echo $(APP) | tr A-Z a-z)
# One compiler per core by default, about 0.5 GiB each; three keep a cold build under 2 GiB.
SWIFT_JOBS ?= 3
CONFIGURATION ?= Debug
SNAPSHOTS ?= .build/snapshots
# __IF_IOS__
# The existing simulator of this name with the newest system. None is created.
SIMULATOR ?= iPhone 17
XCODEBUILD := xcodebuild -project $(APP).xcodeproj -scheme $(APP) -configuration $(CONFIGURATION) \
  -derivedDataPath .build/xcode -packageAuthorizationProvider netrc -jobs $(SWIFT_JOBS)
# A test run on that simulator; the slot boots it first and shuts it down when nobody has used it for a while.
define simulator
"$$($(SWIFT_STANDARD) tool xcodegen)" generate --quiet
@id="$$(xcrun simctl list devices available | sed -n 's/^ *$(SIMULATOR) (\([0-9A-F-]*\)) .*/\1/p' | tail -1)"; \
  test -n "$$id" || { echo "no simulator named $(SIMULATOR): name one of xcrun simctl list devices available in SIMULATOR"; exit 1; }; \
  APPLE_SIM="$$id" TEST_RUNNER_SNAPSHOTS="$(abspath $(SNAPSHOTS))" $(SLOT) --sim --name $(STEP)-apple \
  $(XCODEBUILD) -destination "platform=iOS Simulator,id=$$id" -parallel-testing-enabled NO $(1) test
endef
# __IF_MAC__
# Signing comes from the environment and is never committed: DEVELOPMENT_TEAM, and CODE_SIGN_IDENTITY for another one.
SIGNING := $(if $(DEVELOPMENT_TEAM),CODE_SIGNING_ALLOWED=YES CODE_SIGN_STYLE=Automatic DEVELOPMENT_TEAM="$(DEVELOPMENT_TEAM)" \
  CODE_SIGN_IDENTITY="$(or $(CODE_SIGN_IDENTITY),Apple Development)")
# __END__

# __IF_PIN__
.PHONY: help check basalt-pin lint format test app snapshots
# __IF_LOCAL__
.PHONY: help check lint format test app snapshots
# __END__

help: ## print the targets
	@awk 'BEGIN {FS = ":.*## "} /^[a-z-]+:.*## / {printf "  %-12s %s\n", $$1, $$2}' $(MAKEFILE_LIST)

# __IF_PIN__
check: basalt-pin $(GATE) ## the whole gate, and what CI runs

basalt-pin: ## the basalt-swift pins and the agent rules name one commit
	@r=$$(sed -n 's/^basalt-swift: //p' .claude/rules/basalt-swift.md); m() { git grep -lz jkrumm/basalt-swift -- '*project.yml' '*Package.swift'; }; \
	  test -n "$$r" && m | grep -q . && ! m | xargs -0 grep -L "$$r" | grep .
# __IF_LOCAL__
check: $(GATE) ## the whole gate, and what CI runs
# __END__

lint: ## swift format, SwiftLint and the shared standard, every finding is an error
	swift format lint --strict -r $(SWIFT_FILES)
	"$$($(SWIFT_STANDARD) tool swiftlint)" lint --strict --no-cache --quiet
	$(SWIFT_STANDARD) check

format: ## format the Swift files in place
	swift format --in-place -r $(SWIFT_FILES)

# __IF_MAC__
# One at a time: the tests watch the keyboard focus and wait with a limit.
test: ## run the package's tests
	$(SLOT) --build --name $(STEP)-test swift test --package-path $(KIT) --no-parallel -j $(SWIFT_JOBS)

app: ## generate the Xcode project and build the app into .build/xcode
	"$$($(SWIFT_STANDARD) tool xcodegen)" generate --quiet
	$(SLOT) --build --name $(STEP)-app xcodebuild -project $(APP).xcodeproj -scheme $(APP) -configuration $(CONFIGURATION) \
	  -destination 'platform=macOS' -derivedDataPath .build/xcode -packageAuthorizationProvider netrc \
	  -jobs $(SWIFT_JOBS) $(SIGNING) build

snapshots: ## draw every window, light and dark, into .build/snapshots
	@rm -f "$(SNAPSHOTS)"/*.png
	$(SLOT) --build --name $(STEP)-snapshots swift run --package-path $(KIT) -j $(SWIFT_JOBS) \
	  $(APP)Snapshots --ui-snapshot "$(abspath $(SNAPSHOTS))"
# __IF_IOS__
# One test run in one simulator step: the package's tests, the pictures and the UI test. The test process writes the
# pictures, and it sees only variables named TEST_RUNNER_.
test: ## run every test on the simulator and draw every view into .build/snapshots
	@rm -f "$(SNAPSHOTS)"/*.png
	$(call simulator,)

snapshots: ## only draw every view: light, dark, the smallest width and large text
	@rm -f "$(SNAPSHOTS)"/*.png
	$(call simulator,-only-testing:$(APP)Tests)

app: ## generate the Xcode project and build the app for the simulator into .build/xcode
	"$$($(SWIFT_STANDARD) tool xcodegen)" generate --quiet
	$(SLOT) --build --name $(STEP)-app $(XCODEBUILD) -destination 'generic/platform=iOS Simulator' build
# __END__
