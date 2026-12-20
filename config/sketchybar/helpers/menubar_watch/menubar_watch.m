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
  bool hidden = false, initialized = false;
  CGDirectDisplayID ids[16];
  CGRect displays[16];
  uint32_t count = 0;
  CFAbsoluteTime last_poll = 0, refresh_at = 0;
  while (!stopping && parent > 1 && getppid() == parent) {
    useconds_t interval = 120000;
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
      // init.lua already sets topmost on startup. Only rebuild after a
      // subsequent layout change or wake, never on the initial snapshot.
      if (changed && initialized) refresh_at = now + 1.5;
      initialized = true;
      if (refresh_at && now >= refresh_at) {
        if (sketchybar("--bar hidden=off topmost=window")) {
          fprintf(stderr, "[menubar_watch] rebuilt bar after display change or wake\n");
          hidden = false;
          refresh_at = 0;
        } else {
          refresh_at = now + 1;
        }
      }

      // hidden is global. Ignore inactive screens and transient login bars.
      bool near_top = CGRectContainsPoint(strip, cursor);
      if (near_top || hidden) interval = 40000;
      bool visible = !refresh_at && near_top && menu_visible(target);
      if (visible != hidden &&
          sketchybar(visible ? "--bar hidden=on" : "--bar hidden=off"))
        hidden = visible;
    }
    usleep(interval);
  }
  if (hidden) sketchybar("--bar hidden=off");
  return 0;
}
