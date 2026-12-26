# The Xcode project and scheme, and the app they build. The app's file name carries a
# space: keep $(APP_PATH) and $(PRODUCT) quoted in every recipe.
APP      := GeorgMcal
PRODUCT  := Georg mcal
CONFIG   := Release
DERIVED  := build/DerivedData
APP_PATH := $(DERIVED)/Build/Products/$(CONFIG)/$(PRODUCT).app
# Read from project.yml so the number lives in exactly one place.
VERSION  := $(shell awk -F'"' '/^ *MARKETING_VERSION:/ {print $$2; exit}' project.yml)
# The georg-ds release the design tokens come from. Change it, then `make tokens`.
GEORG_DS := 0.13.0
DMG      := georg-mcal-$(VERSION).dmg

# Signing. Everyday builds are ad-hoc, so anyone can build without a certificate;
# `make release` signs with the family's Developer ID and notarizes. Neither value is
# a secret: the team id is printed in every signed app, and the profile is only the
# name of the keychain item that `notarytool store-credentials` created.
TEAM_ID        := 34BRMF8X9A
NOTARY_PROFILE ?= apple-notary
SIGNING        := CODE_SIGN_IDENTITY=-
# Xcode injects get-task-allow (debugger attach) into anything built with `build`
# rather than `archive`, and Apple rejects a notarization that carries it.
RELEASE_SIGNING := CODE_SIGN_IDENTITY="Developer ID Application" \
	DEVELOPMENT_TEAM=$(TEAM_ID) OTHER_CODE_SIGN_FLAGS=--timestamp \
	CODE_SIGN_INJECT_BASE_ENTITLEMENTS=NO

.PHONY: all project build test run demo install icon tokens dmg release clean

all: build

## Generate the .xcodeproj from project.yml
project:
	xcodegen generate --quiet

## Build the app
build: project
	xcodebuild -project $(APP).xcodeproj -scheme $(APP) -configuration $(CONFIG) \
		-derivedDataPath $(DERIVED) -quiet $(SIGNING) build
	@echo "→ $(APP_PATH)"

## Run the unit tests
test: project
	xcodebuild -project $(APP).xcodeproj -scheme $(APP) \
		-derivedDataPath $(DERIVED) -quiet test

## Build and open the app
run: build
	open "$(APP_PATH)"

## Open a debug build on invented meetings: no permission, no real calendar
demo: CONFIG = Debug
demo: build
	open -n "$(APP_PATH)" --args --demo

## Install into /Applications
install: build
	rm -rf "/Applications/$(PRODUCT).app"
	cp -R "$(APP_PATH)" /Applications/
	@echo "Installed in /Applications/$(PRODUCT).app"

## Regenerate the app icon from docs/assets/icon.svg
icon:
	swift Tools/make-app-icon.swift docs/assets/icon.svg \
		Sources/Resources/Assets.xcassets/AppIcon.appiconset

## Fetch georg-ds's tokens.json for GEORG_DS and regenerate the Swift tokens
tokens:
	gh release download v$(GEORG_DS) -R shipibo-studio/georg-ds -p tokens.json \
		-D Tools/georg-ds --clobber
	swift Tools/make-tokens.swift Tools/georg-ds/tokens.json \
		Sources/Design/GeorgTokens+Generated.swift

## Build the disk image (ad-hoc signed: for your own machines)
dmg: build
	Tools/make-dmg.sh "$(APP_PATH)" $(DMG)

## Build the disk image to publish: Developer ID, notarized and stapled
# The app is notarized before it goes into the image, so its own ticket travels with
# it to /Applications; then the image is signed, notarized and stapled as well.
release: SIGNING = $(RELEASE_SIGNING)
release: clean build
	Tools/notarize.sh "$(APP_PATH)" $(TEAM_ID) $(NOTARY_PROFILE)
	Tools/make-dmg.sh "$(APP_PATH)" $(DMG)
	Tools/notarize.sh $(DMG) $(TEAM_ID) $(NOTARY_PROFILE)
	@echo "→ $(DMG) is ready to publish"

clean:
	rm -rf build $(APP).xcodeproj
