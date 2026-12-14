// Standalone, short-lived AC or battery session. The process owns the sleep override
// and restores it on EOF, heartbeat timeout, ineligible power, display attach or expiry.
#import <Foundation/Foundation.h>
#import <IOKit/IOKitLib.h>
#import <IOKit/ps/IOPowerSources.h>
#import <IOKit/pwr_mgt/IOPMLib.h>
#import <CoreGraphics/CoreGraphics.h>
#include <poll.h>
#include <unistd.h>
#include <signal.h>
#include <stdio.h>
#include <errno.h>
#include <string.h>
#include <math.h>

static volatile sig_atomic_t stopped = 0;
static void stopSignal(int n) { (void)n; stopped = 1; }
// XNU RootDomainUserClient selector kPMSetClamshellSleepState (12).
static BOOL setClamshell(io_connect_t c, BOOL disable) {
    uint64_t in = disable ? 1 : 0;
    uint32_t out = 0;
    return IOConnectCallScalarMethod(c, 12, &in, 1, NULL, &out) == KERN_SUCCESS;
}
static BOOL hasExternal(void) {
    CGDirectDisplayID ids[32]; uint32_t n = 0;
    // On enumeration failure do not interfere with desktop-mode policy.
    if (CGGetOnlineDisplayList(32, ids, &n) != kCGErrorSuccess) return YES;
    for (uint32_t i = 0; i < n; ++i) if (!CGDisplayIsBuiltin(ids[i])) return YES;
    return NO;
}
static BOOL safePower(void) {
    if ([NSProcessInfo processInfo].thermalState >= NSProcessInfoThermalStateSerious) return NO;
    CFTypeRef info = IOPSCopyPowerSourcesInfo();
    if (!info) return NO;
    CFArrayRef list = IOPSCopyPowerSourcesList(info);
    BOOL safe = NO;
    if (list) {
        for (CFIndex i = 0; i < CFArrayGetCount(list); ++i) {
            CFDictionaryRef d = IOPSGetPowerSourceDescription(info, CFArrayGetValueAtIndex(list, i));
            if (!d) continue;
            NSDictionary *p = (__bridge NSDictionary *)d;
            if (![p[@"Type"] isEqual:@"InternalBattery"]) continue;
            NSNumber *cur = p[@"Current Capacity"], *max = p[@"Max Capacity"];
            BOOL ac = [p[@"Power Source State"] isEqual:@"AC Power"];
            BOOL battery = [p[@"Power Source State"] isEqual:@"Battery Power"];
            double fraction = max.doubleValue > 0 && cur && max ? cur.doubleValue / max.doubleValue : -1;
            safe = (ac || battery) && isfinite(fraction) && fraction >= 0.20 && fraction <= 1;
            break;
        }
        CFRelease(list);
    }
    CFRelease(info);
    return safe;
}
static BOOL lidOpen(io_service_t root) {
    CFTypeRef value = IORegistryEntryCreateCFProperty(root, CFSTR("AppleClamshellState"), kCFAllocatorDefault, 0);
    BOOL open = value && CFGetTypeID(value) == CFBooleanGetTypeID() && !CFBooleanGetValue((CFBooleanRef)value);
    if (value) CFRelease(value);
    return open;
}
int main(int argc, const char *argv[]) {
    if (argc != 1) return 6;
    (void)argv;
    @autoreleasepool {
        signal(SIGTERM, stopSignal); signal(SIGINT, stopSignal); signal(SIGPIPE, SIG_IGN);
        io_service_t root = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("IOPMrootDomain"));
        if (!root) return 2;
        io_connect_t c = IO_OBJECT_NULL;
        if (!lidOpen(root) || !safePower() || hasExternal() || IOServiceOpen(root, mach_task_self(), 0, &c) != KERN_SUCCESS) { IOObjectRelease(root); return 3; }
        IOObjectRelease(root);
        IOPMAssertionID system = kIOPMNullAssertionID, idle = kIOPMNullAssertionID;
        BOOL applied = NO; int result = 4;
        if (IOPMAssertionCreateWithName(CFSTR("PreventSystemSleep"), kIOPMAssertionLevelOn, CFSTR("LogoGlow temporary lid light"), &system) == kIOReturnSuccess &&
            IOPMAssertionCreateWithName(CFSTR("PreventUserIdleSystemSleep"), kIOPMAssertionLevelOn, CFSTR("LogoGlow temporary lid light"), &idle) == kIOReturnSuccess &&
            !stopped && safePower() && !hasExternal()) {
            applied = setClamshell(c, YES);
            if (applied) {
                puts("READY"); fflush(stdout); result = 0;
                double start = [NSProcessInfo processInfo].systemUptime, beat = start, refresh = start;
                // Wall time also bounds the session if a sleep occurs despite the assertions.
                NSTimeInterval wall = [NSDate date].timeIntervalSince1970;
                while (!stopped) {
                    @autoreleasepool {
                        double now = [NSProcessInfo processInfo].systemUptime;
                        if (now-start >= 1800 || [NSDate date].timeIntervalSince1970-wall >= 1800 || now-beat >= 6 || !safePower() || hasExternal()) break;
                        struct pollfd f = { STDIN_FILENO, POLLIN, 0 };
                        int r = poll(&f, 1, 250);
                        if (r < 0 && errno != EINTR) break;
                        if (r > 0) {
                            if (f.revents & (POLLHUP|POLLERR|POLLNVAL)) break;
                            if (f.revents & POLLIN) { char buf[64]; ssize_t n = read(STDIN_FILENO, buf, sizeof(buf)); if (n <= 0) break; beat = [NSProcessInfo processInfo].systemUptime; }
                        }
                        if (now-refresh >= 2) { if (!setClamshell(c, YES)) break; refresh = now; }
                    }
                }
            }
        }
        // Do not clear powerd's clamshell bit in normal external-display mode.
        if (applied && !hasExternal()) { if (!setClamshell(c, NO)) result = 5; }
        if (idle != kIOPMNullAssertionID) IOPMAssertionRelease(idle);
        if (system != kIOPMNullAssertionID) IOPMAssertionRelease(system);
        IOServiceClose(c);
        return result;
    }
}
