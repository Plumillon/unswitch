PACKAGES := packages/core packages/adapters/claude_code packages/adapters/codex packages/adapters/cursor packages/adapters/registry cli
BIN_DIR ?= $(HOME)/.local/bin

.PHONY: get analyze test build install uninstall check-core app install-app release icon

get:
	dart pub get

analyze:
	@for p in $(PACKAGES); do (cd $$p && dart analyze) || exit 1; done
	cd app && flutter analyze

test:
	@for p in packages/core packages/adapters/claude_code packages/adapters/codex packages/adapters/cursor cli; do (cd $$p && dart test) || exit 1; done
	cd app && flutter test

build:
	mkdir -p build
	dart compile exe cli/bin/unswitch.dart -o build/unswitch

install: build
	mkdir -p $(BIN_DIR)
	cp build/unswitch $(BIN_DIR)/unswitch

APP := app/build/macos/Build/Products/Release/Unswitch.app

# The app carries its own unswitch (Contents/Helpers: "Unswitch" and "unswitch"
# would collide in Contents/MacOS on a case-insensitive disk). Re-signed ad hoc
# after the copy; a release build signs it with the Developer ID instead.
app: build
	cd app && flutter build macos --release
	mkdir -p $(APP)/Contents/Helpers
	cp build/unswitch $(APP)/Contents/Helpers/unswitch
	codesign --force --deep --sign - $(APP)

# Login items register the app at its path: enable "Open at login" from this copy.
install-app: app
	rm -rf /Applications/Unswitch.app
	cp -R $(APP) /Applications/

# A disk image for others: tool/release.sh lists the variables it needs.
release:
	tool/release.sh

# Redraws the app icon (tool/make_icon.swift) at every size macOS asks for.
ICONS := app/macos/Runner/Assets.xcassets/AppIcon.appiconset
icon:
	mkdir -p build
	swift tool/make_icon.swift build/icon.png
	@for n in 16 32 64 128 256 512 1024; do sips -z $$n $$n build/icon.png --out $(ICONS)/app_icon_$$n.png >/dev/null; done

uninstall:
	rm -f $(BIN_DIR)/unswitch

# Acceptance check: core must not name any agent.
check-core:
	@! grep -rniE 'claude|anthropic' packages/core --include='*.dart' --include='*.jsonl' --include='*.yaml' \
		&& echo "packages/core is agent-agnostic"
