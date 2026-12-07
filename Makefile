TARGET := iphone:clang:latest:15.0
INSTALL_TARGET_PROCESSES = WhatsApp WhatsAppSMB
ARCHS = arm64 arm64e
THEOS_PACKAGE_SCHEME = rootless

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = Fr33d0mWAFreedom

Fr33d0mWAFreedom_FILES = Tweak.x Settings.m JailedHook.m Fr33d0mWelcome.xm
Fr33d0mWAFreedom_CFLAGS = -fobjc-arc
Fr33d0mWAFreedom_FRAMEWORKS = UIKit Foundation CoreFoundation CoreData Photos AudioToolbox LocalAuthentication

include $(THEOS_MAKE_PATH)/tweak.mk
