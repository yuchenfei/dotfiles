#import <Foundation/Foundation.h>
#import <CoreGraphics/CoreGraphics.h>
#include <signal.h>
#include <unistd.h>
#include "../sketchybar.h"

static volatile sig_atomic_t stopping;

static void stop(int signal_number) {
  (void)signal_number;
  stopping = 1;
}

static bool menu_visible(const CGRect *displays, uint32_t count) {
  NSArray *windows = CFBridgingRelease(CGWindowListCopyWindowInfo(
      kCGWindowListOptionOnScreenOnly | kCGWindowListExcludeDesktopElements,
      kCGNullWindowID));
  CGWindowLevel level = CGWindowLevelForKey(kCGMainMenuWindowLevelKey);
  for (NSDictionary *window in windows) {
    if ([window[(id)kCGWindowLayer] intValue] != level ||
        ![window[(id)kCGWindowOwnerName] isEqualToString:@"Window Server"] ||
        [window[(id)kCGWindowAlpha] doubleValue] <= 0)
      continue;

    // Window titles can be redacted. Match the full-width bar even mid-slide.
    CGRect bounds;
    if (!CGRectMakeWithDictionaryRepresentation(
            (__bridge CFDictionaryRef)window[(id)kCGWindowBounds], &bounds))
      continue;
    for (uint32_t i = 0; i < count; ++i) {
      CGRect display = displays[i];
      CGPoint top = CGPointMake(CGRectGetMidX(display), CGRectGetMinY(display));
      if (CGRectGetWidth(bounds) == CGRectGetWidth(display) &&
          CGRectContainsPoint(bounds, top))
        return true;
    }
  }
  return false;
}

int main(void) {
  alarm(0);
  signal(SIGTERM, stop);
  signal(SIGINT, stop);
  pid_t parent = getppid();
  bool hidden = false;
  int ticks = 0;
  while (!stopping && parent > 1 && getppid() == parent) {
    @autoreleasepool {
      CGDirectDisplayID ids[16];
      CGRect displays[16];
      uint32_t count = 0;
      if (CGGetActiveDisplayList(16, ids, &count) != kCGErrorSuccess || !count) {
        usleep(100000);
        continue;
      }
      CGEventRef event = CGEventCreate(NULL);
      CGPoint cursor = event ? CGEventGetLocation(event) : CGPointZero;
      if (event) CFRelease(event);
      bool near_top = false;
      for (uint32_t i = 0; i < count; ++i) {
        displays[i] = CGDisplayBounds(ids[i]);
        CGRect strip = displays[i];
        strip.size.height = 40;
        near_top |= CGRectContainsPoint(strip, cursor);
      }

      // Check keyboard reveals at idle too. Keep watching while a menu is open.
      if (near_top || hidden || ticks-- <= 0) {
        bool visible = menu_visible(displays, count);
        if (visible != hidden) {
          sketchybar(visible ? "--bar hidden=on" : "--bar hidden=off");
          hidden = visible;
        }
        ticks = 24;
      }
    }
    usleep(40000);
  }
  if (hidden) sketchybar("--bar hidden=off");
  return 0;
}
