APP = build/RedQuit.app
DEST = $(HOME)/Applications/RedQuit.app
AGENT = $(HOME)/Library/LaunchAgents/dev.local.RedQuit.plist

# Signing with one lasting certificate keeps the Accessibility permission across rebuilds.
CERT := ClaudeTouchBar Local Signing
SIGN := $(shell security find-identity -p codesigning | grep -q "$(CERT)" && echo "$(CERT)" || echo -)

build:
	mkdir -p $(APP)/Contents/MacOS $(APP)/Contents/Resources
	cp Info.plist $(APP)/Contents/
	cp Resources/RedQuit.icns $(APP)/Contents/Resources/
	swiftc -O main.swift -o $(APP)/Contents/MacOS/RedQuit
	codesign --force --sign "$(SIGN)" $(APP)

# A zip for GitHub releases that runs on Apple silicon and Intel.
dist: build
	for a in arm64 x86_64; do swiftc -O -target $$a-apple-macosx13.0 main.swift -o build/RedQuit-$$a || exit 1; done
	lipo -create build/RedQuit-arm64 build/RedQuit-x86_64 -output $(APP)/Contents/MacOS/RedQuit
	codesign --force --sign "$(SIGN)" $(APP)
	rm -f build/RedQuit.zip
	ditto -c -k --keepParent $(APP) build/RedQuit.zip

icon:
	mkdir -p build/RedQuit.iconset Resources
	swift scripts/icon.swift Resources/icon.png
	for s in 16 32 128 256 512; do \
	  sips -z $$s $$s Resources/icon.png --out build/RedQuit.iconset/icon_$${s}x$${s}.png >/dev/null; \
	  d=$$((s*2)); sips -z $$d $$d Resources/icon.png --out build/RedQuit.iconset/icon_$${s}x$${s}@2x.png >/dev/null; done
	iconutil -c icns build/RedQuit.iconset -o Resources/RedQuit.icns

install: build
	-pkill -x RedQuit
	mkdir -p $(HOME)/Applications $(HOME)/Library/LaunchAgents
	rm -rf $(DEST)
	cp -R $(APP) $(DEST)
	cp LaunchAgent.plist $(AGENT)
	open -g $(DEST)

uninstall:
	-pkill -x RedQuit
	rm -rf $(DEST) $(AGENT)

.PHONY: build dist icon install uninstall
