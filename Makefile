ARCHS = arm64 arm64e
TARGET = iphone:clang:latest:15.0
THEOS_PACKAGE_SCHEME = rootless

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = Fr33d0mWAFreedom
Fr33d0mWAFreedom_FILES = Tweak.xm
Fr33d0mWAFreedom_CFLAGS = -fobjc-arc
Fr33d0mWAFreedom_FRAMEWORKS = UIKit
Fr33d0mWAFreedom_EXTRA_FRAMEWORKS =

include $(THEOS_MAKE_PATH)/tweak.mk

after-install::
	install.exec "killall -9 WhatsApp || true"
