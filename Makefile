SHELL := /bin/bash
APP := .build/Quota Board.app
DEST := $(HOME)/Applications/Quota Board.app
SWIFT := xcrun swiftc -swift-version 6 -O
SOURCES := Sources/main.swift Sources/Quota.swift

RESOURCES := Resources/skins.css Resources/skins.js Resources/board.css Resources/board.js Resources/index.html

.PHONY: build package install demo run test hotkey unhotkey

build:
	mkdir -p "$(APP)/Contents/MacOS" "$(APP)/Contents/Resources" .build/Board.iconset
	$(SWIFT) $(SOURCES) -o "$(APP)/Contents/MacOS/QuotaBoard"
	xcrun swift Sources/Icon.swift
	iconutil -c icns .build/Board.iconset -o "$(APP)/Contents/Resources/Board.icns"
	cp Info.plist "$(APP)/Contents/"
	cp $(RESOURCES) "$(APP)/Contents/Resources/"
	codesign --force --sign - "$(APP)"

package: build
	@set -eu; stage="$$(mktemp -d .build/release.XXXXXXXX)"; trap 'rm -rf "$$stage"' EXIT; app="$$stage/Quota Board.app"; \
	mkdir -p "$$app/Contents/MacOS" "$$app/Contents/Resources"; \
	cp Info.plist "$$app/Contents/"; \
	cp LICENSE $(RESOURCES) "$(APP)/Contents/Resources/Board.icns" "$$app/Contents/Resources/"; \
	for arch in arm64 x86_64; do \
		$(SWIFT) -target "$$arch-apple-macosx14.0" -module-name QuotaBoard $(SOURCES) -o "$$stage/$$arch"; \
	done; \
	xcrun lipo -create "$$stage/arm64" "$$stage/x86_64" -output "$$app/Contents/MacOS/QuotaBoard"; \
	codesign --force --sign - "$$app"; \
	codesign --verify --strict --all-architectures "$$app"; \
	ditto -c -k --norsrc --keepParent "$$app" "$$stage/QuotaBoard-macOS.zip"; \
	mv "$$stage/QuotaBoard-macOS.zip" .build/QuotaBoard-macOS.zip

install: build
	@set -eu; dest="$(DEST)"; if [[ -e "$$dest" ]]; then \
		[[ "$$(plutil -extract CFBundleIdentifier raw "$$dest/Contents/Info.plist")" = io.github.quotaboard.app ]] || { echo "Another app owns $$dest"; exit 1; }; \
		[[ ! -e "$$dest.previous" ]] || { echo "Move $$dest.previous before updating"; exit 1; }; \
		mv "$$dest" "$$dest.previous"; fi; \
	mkdir -p "$(HOME)/Applications"; ditto "$(APP)" "$$dest"; codesign --verify --strict "$$dest"

demo: build
	"$(APP)/Contents/MacOS/QuotaBoard" --demo

run: build
	"$(APP)/Contents/MacOS/QuotaBoard"

test: build
	$(SWIFT) Sources/Quota.swift Tests/Parser.swift -o .build/Parser
	.build/Parser
	$(SWIFT) Sources/Shortcut.swift -o .build/shortcut
	$(SWIFT) -DVERIFY $(SOURCES) Tests/Render.swift -o .build/Render
	.build/Render --demo

hotkey:
	bash hotkey.sh install

unhotkey:
	bash hotkey.sh remove
