# On the Mac where this was written, other projects build too, so the heavy commands take turns. Elsewhere there is
# no such file, and nothing waits.
TURNS := $(HOME)/Projects/.heavy-job.lock
LOCK := $(if $(wildcard $(TURNS)),lockf -k -t 7200 $(TURNS))

SIMULATOR := iPhone 17

.PHONY: help next test web-test page app verify

help:
	@$(if $(wildcard PLAN.md),echo "make next    the slices that are ready to build")
	@echo "make test    tests in Swift and TypeScript, no simulator"
	@echo "make page    builds the order page into the app"
	@echo "make app     both apps and their interface tests, on one simulator"
	@echo "make verify  everything that exists so far"

next:
	@python3 scripts/next.py PLAN.md PROGRESS.md

# A test process can end early and still report success. So the tests that ran are counted.
# The count looks for the plain signs of a report, so it doesn't get those of Apple's symbol font.
test: web-test
	@python3 scripts/test_next.py
	@python3 scripts/test_count_tests.py
	@mkdir -p build
	@$(LOCK) bash -c 'set -o pipefail; SWT_SF_SYMBOLS_ENABLED=0 swift test 2>&1 | tee build/test.log'
	@python3 scripts/count_tests.py build/test.log Tests

ifeq ($(wildcard Web/package.json),)
web-test:
	@echo "No tests in TypeScript yet. They come with slice S02."
else
web-test:
	@$(if $(wildcard Web/node_modules/.bin/tsc),Web/node_modules/.bin/tsc --noEmit -p Web,echo "The types are not checked: run npm ci in Web first.")
	@node --test "Web/tests/**/*.test.ts"
endif

ifeq ($(wildcard Web/page/build.ts),)
page:
	@echo "No order page yet. It comes with slice S06."
else
page:
	@node Web/page/build.ts
endif

# One lock for the whole run. The simulator is shut down at the end, also after a failure,
# but not when it was running before: then somebody else is using it.
# On a busy Mac, an app can fail to start while the simulator is still booting. So this waits, for at most 5 minutes.
ifeq ($(wildcard Apps/project.yml),)
app:
	@echo "No apps yet. They come with slice S07."
else
app:
	@cd Apps && xcodegen generate --quiet
	@rm -rf build/Apps.xcresult
	@$(LOCK) bash -c 'xcrun simctl list devices booted | grep -qF "$(SIMULATOR) (" || \
		trap "xcrun simctl shutdown \"$(SIMULATOR)\" 2>/dev/null" EXIT; \
		perl -e "alarm shift; exec @ARGV" 300 xcrun simctl bootstatus "$(SIMULATOR)" -b >/dev/null || \
		{ echo "The simulator $(SIMULATOR) did not boot."; exit 1; }; \
		xcodebuild test -project Apps/Bridgeport.xcodeproj -scheme Bridgeport \
		-destination "platform=iOS Simulator,name=$(SIMULATOR)" -parallel-testing-enabled NO \
		-derivedDataPath build/DerivedData -resultBundlePath build/Apps.xcresult'
endif

verify: test app
