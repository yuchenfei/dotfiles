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

static bool menu_visible(CGRect display) {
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
    CGPoint top = CGPointMake(CGRectGetMidX(display), CGRectGetMinY(display));
    if (CGRectGetWidth(bounds) == CGRectGetWidth(display) &&
        CGRectContainsPoint(bounds, top))
      return true;
  }
  return false;
}

int main(void) {
  alarm(0);
  signal(SIGTERM, stop);
  signal(SIGINT, stop);
  pid_t parent = getppid();
  bool hidden = false;
  CGDirectDisplayID ids[16];
  CGRect displays[16];
  uint32_t count = 0;
  CFAbsoluteTime last_poll = 0, refresh_at = 0;
  while (!stopping && parent > 1 && getppid() == parent) {
    @autoreleasepool {
      CGDirectDisplayID current[16];
      uint32_t n = 0;
      if (CGGetActiveDisplayList(16, current, &n) != kCGErrorSuccess || !n ||
          CGDisplayIsAsleep(current[0])) {
        count = 0;
        usleep(100000);
        continue;
      }

      // Sleep can suspend polling without changing the display IDs.
      CFAbsoluteTime now = CFAbsoluteTimeGetCurrent();
      bool changed = n != count || now - last_poll > 2;
      last_poll = now;
      CGRect strip = CGRectNull, target = CGRectNull;
      CGEventRef event = CGEventCreate(NULL);
      CGPoint cursor = event ? CGEventGetLocation(event) : CGPointZero;
      for (uint32_t i = 0; i < n; ++i) {
        CGRect bounds = CGDisplayBounds(current[i]);
        if (i >= count || ids[i] != current[i] || !CGRectEqualToRect(displays[i], bounds))
          changed = true;
        ids[i] = current[i];
        displays[i] = bounds;
        if (event && CGRectContainsPoint(bounds, cursor)) {
          target = strip = bounds;
          strip.size.height = 40;
        }
      }
      if (event) CFRelease(event);
      count = n;

      // SketchyBar 2.24 rebuilds its windows when topmost is reapplied.
      // Wait for the last layout change, not each intermediate wake event.
      if (changed) refresh_at = now + 1.5;
      if (refresh_at && now >= refresh_at) {
        sketchybar("--bar hidden=off topmost=window");
        hidden = false;
        refresh_at = 0;
      }

      // hidden is global. Ignore inactive screens and transient login bars.
      bool visible = !refresh_at && CGRectContainsPoint(strip, cursor) &&
                     menu_visible(target);
      if (visible != hidden) {
        sketchybar(visible ? "--bar hidden=on" : "--bar hidden=off");
        hidden = visible;
      }
    }
    usleep(40000);
  }
  if (hidden) sketchybar("--bar hidden=off");
  return 0;
}
