CC = xcrun clang
CFLAGS = -O2 -Wall -Wextra -Werror -mmacosx-version-min=14.0 -ISources
OBJCFLAGS = $(CFLAGS) -fobjc-arc -fblocks
LIBS = -framework AppKit -framework CoreGraphics -framework IOKit -framework QuartzCore
APP = build/TrackSlider.app
BIN = $(APP)/Contents/MacOS/TrackSlider
SOURCES = Sources/main.m Sources/Trackpad.m Sources/KeyboardLight.m Sources/DisplayLight.m Sources/NotchHUD.m Sources/OnboardingController.m Sources/SliderSession.m Sources/Gesture.c

.PHONY: all run test test-hud test-guide probe-light probe-trackpad

all: $(BIN)

$(BIN): $(SOURCES) $(wildcard Sources/*.h) Info.plist Makefile
	mkdir -p $(APP)/Contents/MacOS
	cp Info.plist $(APP)/Contents/Info.plist
	$(CC) $(OBJCFLAGS) $(SOURCES) $(LIBS) -o $@
	codesign --force --sign - $(APP)

run: all
	open $(APP)

build:
	mkdir -p $@

build/gesture-tests: Tests/GestureTests.c Sources/Gesture.c Sources/Gesture.h Sources/Contact.h | build
	$(CC) $(CFLAGS) Tests/GestureTests.c Sources/Gesture.c -o $@

build/light-probe: Tests/LightProbe.m Sources/KeyboardLight.m Sources/KeyboardLight.h | build
	$(CC) $(OBJCFLAGS) Tests/LightProbe.m Sources/KeyboardLight.m -framework Foundation -o $@

build/contact-probe: Tests/ContactProbe.m Sources/Trackpad.m Sources/Trackpad.h Sources/Contact.h | build
	$(CC) $(OBJCFLAGS) Tests/ContactProbe.m Sources/Trackpad.m $(LIBS) -o $@

test: build/gesture-tests build/session-tests
	build/gesture-tests
	build/session-tests

test-hud: build/hud-motion-tests
	build/hud-motion-tests

test-guide: build/guide-swipe-tests
	build/guide-swipe-tests

build/guide-swipe-tests: Tests/GuideSwipeTests.m Sources/OnboardingController.m Sources/OnboardingController.h Sources/Gesture.h Sources/Contact.h | build
	$(CC) $(OBJCFLAGS) Tests/GuideSwipeTests.m Sources/OnboardingController.m $(LIBS) -o $@

build/hud-motion-tests: Tests/HUDMotionTests.m Sources/NotchHUD.m Sources/NotchHUD.h Sources/Gesture.h Sources/Contact.h | build
	$(CC) $(OBJCFLAGS) Tests/HUDMotionTests.m Sources/NotchHUD.m $(LIBS) -o $@

build/session-tests: Tests/SessionTests.m Sources/SliderSession.m Sources/Gesture.c Sources/SliderSession.h Sources/Gesture.h Sources/Contact.h | build
	$(CC) $(OBJCFLAGS) Tests/SessionTests.m Sources/SliderSession.m Sources/Gesture.c $(LIBS) -o $@

probe-light: build/light-probe
	build/light-probe --sweep

probe-trackpad: build/contact-probe
	build/contact-probe
