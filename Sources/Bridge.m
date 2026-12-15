#import "Bridge.h"
NSObject *LGCreateClient(Class cls) { return [[cls alloc] init]; }
#import <Carbon/Carbon.h>
static EventHotKeyRef LGKey;
static EventHandlerRef LGHandler;
static void (*LGCallback)(void);
static OSStatus LGKeyHandler(EventHandlerCallRef next, EventRef event, void *data) {
    EventHotKeyID keyID;
    OSStatus result = GetEventParameter(event, kEventParamDirectObject, typeEventHotKeyID, NULL, sizeof(keyID), NULL, &keyID);
    if (result == noErr && keyID.signature == 0x4C474C57 && keyID.id == 1 && LGCallback) { LGCallback(); return noErr; }
    return eventNotHandledErr;
}
void LGRemoveHotKey(void) {
    if (LGKey) { UnregisterEventHotKey(LGKey); LGKey = NULL; }
    if (LGHandler) { RemoveEventHandler(LGHandler); LGHandler = NULL; }
    LGCallback = NULL;
}
bool LGInstallHotKey(unsigned int keyCode, void (*callback)(void)) {
    LGRemoveHotKey();
    EventTypeSpec event = { kEventClassKeyboard, kEventHotKeyPressed };
    if (InstallEventHandler(GetApplicationEventTarget(), LGKeyHandler, 1, &event, NULL, &LGHandler) != noErr) return false;
    EventHotKeyID key = {0x4C474C57, 1};
    if (RegisterEventHotKey(keyCode, cmdKey | optionKey, key, GetApplicationEventTarget(), 0, &LGKey) != noErr) { LGRemoveHotKey(); return false; }
    LGCallback = callback;
    return true;
}
#import <IOKit/IOKitLib.h>
#import <CoreGraphics/CoreGraphics.h>
bool LGRestoreClamshellSleep(void) {
    CGDirectDisplayID ids[32]; uint32_t n = 0;
    if (CGGetOnlineDisplayList(32, ids, &n) != kCGErrorSuccess) return false;
    for (uint32_t i = 0; i < n; ++i) if (!CGDisplayIsBuiltin(ids[i])) return true;
    io_service_t root = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("IOPMrootDomain"));
    if (!root) return false;
    io_connect_t c = IO_OBJECT_NULL;
    kern_return_t r = IOServiceOpen(root, mach_task_self(), 0, &c);
    IOObjectRelease(root);
    if (r != KERN_SUCCESS) return false;
    uint64_t in = 0; uint32_t out = 0;
    r = IOConnectCallScalarMethod(c, 12, &in, 1, NULL, &out);
    IOServiceClose(c);
    return r == KERN_SUCCESS;
}
