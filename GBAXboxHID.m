#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import <CoreFoundation/CoreFoundation.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <dispatch/dispatch.h>
#import <dlfcn.h>
#import <stdint.h>

typedef int IOReturn;
typedef uint32_t IOHIDReportType;

typedef void *(*XHCreateManager)(CFAllocatorRef, uint32_t);
typedef void (*XHSetMatching)(void *, CFDictionaryRef);
typedef void (*XHRegisterMatching)(void *, void *, void *);
typedef void (*XHRegisterRemoval)(void *, void *, void *);
typedef void (*XHSchedule)(void *, CFRunLoopRef, CFStringRef);
typedef int (*XHOpen)(void *, uint32_t);
typedef CFSetRef (*XHCopyDevices)(void *);
typedef int (*XHDeviceOpen)(void *, uint32_t);
typedef void (*XHDeviceSchedule)(void *, CFRunLoopRef, CFStringRef);
typedef void (*XHRegisterReport)(void *, uint8_t *, long, void *, void *);
typedef CFTypeRef (*XHGetProperty)(void *, CFStringRef);
typedef int (*XHDeviceSetReport)(void *, IOHIDReportType, CFIndex, const uint8_t *, CFIndex);

enum {
    GBAButtonUp = 33,
    GBAButtonDown = 39,
    GBAButtonLeft = 35,
    GBAButtonRight = 37,
    GBAButtonA = 8,
    GBAButtonB = 9,
    GBAButtonL = 10,
    GBAButtonR = 11,
    GBAButtonStart = 1,
    GBAButtonSelect = 0,
};

static XHCreateManager gCreateManager;
static XHSetMatching gSetMatching;
static XHRegisterMatching gRegisterMatching;
static XHRegisterRemoval gRegisterRemoval;
static XHSchedule gSchedule;
static XHOpen gOpen;
static XHCopyDevices gCopyDevices;
static XHDeviceOpen gDeviceOpen;
static XHDeviceSchedule gDeviceSchedule;
static XHRegisterReport gRegisterReport;
static XHGetProperty gGetProperty;
static XHDeviceSetReport gSetReport;

static void *gManager;
static void *gDevice;
static uint8_t gReport[64];
static uint64_t gButtons;
static uint64_t gLastShownButtons;
static BOOL gLastShownShare;
static BOOL gLastShare;
static BOOL gLastX;
static BOOL gLastCombo;
static BOOL gStarted;
static void (*gOriginalUpdate)(id, SEL);

static void XHLog(NSString *text);

// Rumble: the report ID and length were verified on the user's controller
// (045E:0B13) by scanning candidate formats on iOS 8.4.1.
static const CFIndex kRumbleReportID = 3;
static const CFIndex kRumbleReportLength = 9;
static BOOL gRumbleEnabled = YES;
static NSTimeInterval gLastRumbleTime = 0;
static const NSTimeInterval kRumbleMinInterval = 0.06;
static NSUInteger gRumbleLevel = 1;   // 0 = off, 1..3 = strength
static const uint8_t kRumbleStrength[4] = { 0x00, 0x40, 0x80, 0xFF };

static void XHRumble(uint8_t low, uint8_t high, NSTimeInterval duration);

// Feedback patterns use rumble itself, so no on-screen overlay is needed.
static void XHRumblePattern(NSArray *pulses) {
    NSTimeInterval delay = 0;
    for (NSArray *pulse in pulses) {
        uint8_t strength = (uint8_t)[pulse[0] unsignedIntValue];
        NSTimeInterval duration = [pulse[1] doubleValue];
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(delay * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{
            XHRumble(strength, strength, duration);
        });
        delay += duration + 0.09;
    }
}

static void XHRumble(uint8_t low, uint8_t high, NSTimeInterval duration) {
    if (!gDevice || !gSetReport) return;
    if (!gRumbleEnabled && low > 0) return;   // feedback pulses still work when off
    NSTimeInterval now = [NSDate timeIntervalSinceReferenceDate];
    if (now - gLastRumbleTime < kRumbleMinInterval) return;
    gLastRumbleTime = now;

    uint8_t packet[9] = { 0x03, 0x0F, 0x00, 0x00, low, high, 0xFF, 0x00, 0xEB };
    IOReturn result = gSetReport(gDevice, 1 /* kIOHIDReportTypeOutput */,
                                 kRumbleReportID, packet, kRumbleReportLength);
    XHLog([NSString stringWithFormat:@"rumble low=%u high=%u ret=0x%08X", low, high, result]);

    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(duration * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        if (!gDevice) return;
        uint8_t stop[9] = { 0x03, 0x0F, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00 };
        gSetReport(gDevice, 1, kRumbleReportID, stop, kRumbleReportLength);
    });
}

// Rumble on a game button press, scaled by the user's selected level.
static void XHRumbleForButton(NSUInteger button) {
    if (gRumbleLevel == 0) return;
    uint8_t strength = kRumbleStrength[gRumbleLevel];
    switch (button) {
        case GBAButtonB:
            // B is the attack button in this setup, so it gets the hit pulse.
            XHRumble(strength, strength, 0.06);
            break;
        case GBAButtonL:
        case GBAButtonR:
            XHRumble(strength, strength, 0.12);
            break;
        default:
            break;
    }
}

// X cycles strength, Y held for a second toggles rumble. Both give feedback
// through rumble patterns instead of drawing anything on screen.
static void XHToggleRumble(void) {
    gRumbleEnabled = !gRumbleEnabled;
    XHLog([NSString stringWithFormat:@"rumble %@", gRumbleEnabled ? @"on" : @"off"]);
    if (gRumbleEnabled) {
        XHRumblePattern(@[@[@0xFF, @0.30]]);
    } else {
        XHRumblePattern(@[@[@0xFF, @0.08], @[@0xFF, @0.08]]);
    }
}

static void XHCycleLevel(void) {
    gRumbleLevel = (gRumbleLevel + 1) % 4;
    XHLog([NSString stringWithFormat:@"level %lu", (unsigned long)gRumbleLevel]);
    if (gRumbleLevel == 0) {
        XHRumblePattern(@[@[@0xFF, @0.06], @[@0xFF, @0.06], @[@0xFF, @0.06]]);
    } else {
        NSMutableArray *pulses = [NSMutableArray array];
        for (NSUInteger i = 0; i < gRumbleLevel; i++) [pulses addObject:@[@0xFF, @0.08]];
        XHRumblePattern(pulses);
    }
}

static void XHLog(NSString *text) {
    NSString *line = [NSString stringWithFormat:@"%@ %@\n", [NSDate date], text];
    FILE *file = fopen("/var/mobile/Documents/GBAXboxHID.log", "a");
    if (file) {
        fputs(line.UTF8String, file);
        fclose(file);
    }
}

static void XHSetStatus(NSString *text) {
    (void)text;
}

static int XHIntProperty(void *device, CFStringRef key) {
    CFTypeRef value = gGetProperty(device, key);
    if (!value) return 0;
    int result = 0;
    if (CFGetTypeID(value) == CFNumberGetTypeID()) {
        CFNumberGetValue((CFNumberRef)value, kCFNumberIntType, &result);
    }
    CFRelease(value);
    return result;
}

static void XHUpdateGameInput(void);
static void XHCycleLevel(void);
static void XHToggleRumble(void);
static void XHOpenEmulatorMenu(void);

static void XHInputReport(void *context, IOReturn result, void *sender,
                          IOHIDReportType type, uint32_t reportID,
                          uint8_t *report, CFIndex reportLength) {
    if (result != 0 || type != 0 || reportLength < 16 || report[0] != 0x01) return;

    uint8_t b14 = report[14];
    uint8_t b15 = report[15];
    uint64_t buttons = 0;

    if (b14 & 0x01) buttons |= 1ULL << GBAButtonA;
    if (b14 & 0x02) buttons |= 1ULL << GBAButtonB;
    // X and Y drive rumble settings instead of L/R. LB/RB/LT/RT still give L and R.
    if (b14 & 0x40) buttons |= 1ULL << GBAButtonL;      // LB
    if (b14 & 0x80) buttons |= 1ULL << GBAButtonR;      // RB
    if (b15 & 0x04) buttons |= 1ULL << GBAButtonSelect; // View
    if (b15 & 0x08) buttons |= 1ULL << GBAButtonStart;  // Menu
    if (b15 & 0x10) buttons |= 1ULL << GBAButtonStart;  // Xbox Guide button

    uint8_t dpad = report[13] & 0x0F;
    if (dpad == 1 || dpad == 2 || dpad == 8) buttons |= 1ULL << GBAButtonUp;
    if (dpad == 2 || dpad == 3 || dpad == 4) buttons |= 1ULL << GBAButtonRight;
    if (dpad == 4 || dpad == 5 || dpad == 6) buttons |= 1ULL << GBAButtonDown;
    if (dpad == 6 || dpad == 7 || dpad == 8) buttons |= 1ULL << GBAButtonLeft;

    int lx = (int)((uint16_t)report[1] | ((uint16_t)report[2] << 8)) - 32768;
    int ly = (int)((uint16_t)report[3] | ((uint16_t)report[4] << 8)) - 32768;
    const int deadzone = 12000;
    if (lx < -deadzone) buttons |= 1ULL << GBAButtonLeft;
    if (lx > deadzone) buttons |= 1ULL << GBAButtonRight;
    if (ly < -deadzone) buttons |= 1ULL << GBAButtonUp;
    if (ly > deadzone) buttons |= 1ULL << GBAButtonDown;

    int lt = (int)((uint16_t)report[9] | ((uint16_t)report[10] << 8)) & 0x03FF;
    int rt = (int)((uint16_t)report[11] | ((uint16_t)report[12] << 8)) & 0x03FF;
    if (lt > 512) buttons |= 1ULL << GBAButtonL;
    if (rt > 512) buttons |= 1ULL << GBAButtonR;

    // X cycles strength. Start+Y toggles rumble. While Y is held, Start is
    // withheld from the game so the combo does not also pause it.
    BOOL xDown = (b14 & 0x08) != 0;
    BOOL yDown = (b14 & 0x10) != 0;
    BOOL startDown = (b15 & 0x08) != 0 || (b15 & 0x10) != 0;
    if (yDown) buttons &= ~(1ULL << GBAButtonStart);

    gButtons = buttons;

    if (xDown && !gLastX) XHCycleLevel();
    BOOL combo = yDown && startDown;
    if (combo && !gLastCombo) XHToggleRumble();
    gLastCombo = combo;
    gLastX = xDown;

    BOOL share = (reportLength >= 17) && (report[16] & 0x01);
    if (share && !gLastShare) {
        XHOpenEmulatorMenu();
    }
    gLastShare = share;

    if (buttons != gLastShownButtons || share != gLastShownShare) {
        gLastShownButtons = buttons;
        gLastShownShare = share;
        NSMutableString *names = [NSMutableString string];
        if (buttons & (1ULL << GBAButtonA)) [names appendString:@"A "];
        if (buttons & (1ULL << GBAButtonB)) [names appendString:@"B "];
        if (buttons & (1ULL << GBAButtonL)) [names appendString:@"L "];
        if (buttons & (1ULL << GBAButtonR)) [names appendString:@"R "];
        if (buttons & (1ULL << GBAButtonStart)) [names appendString:@"Start "];
        if (buttons & (1ULL << GBAButtonSelect)) [names appendString:@"Select "];
        if (buttons & (1ULL << GBAButtonUp)) [names appendString:@"Up "];
        if (buttons & (1ULL << GBAButtonDown)) [names appendString:@"Down "];
        if (buttons & (1ULL << GBAButtonLeft)) [names appendString:@"Left "];
        if (buttons & (1ULL << GBAButtonRight)) [names appendString:@"Right "];
        if (share) [names appendString:@"Share"];
        XHSetStatus([NSString stringWithFormat:@"Xbox HID: ready | %@", names.length ? names : @"-"]);
    }
}

static UIViewController *XHFindEmulationViewController(UIViewController *controller) {
    if (!controller) return nil;
    Class target = objc_getClass("GBAEmulationViewController");
    if (target && [controller isKindOfClass:target]) return controller;

    UIViewController *presented = controller.presentedViewController;
    if (presented) {
        UIViewController *found = XHFindEmulationViewController(presented);
        if (found) return found;
    }
    for (UIViewController *child in controller.childViewControllers) {
        UIViewController *found = XHFindEmulationViewController(child);
        if (found) return found;
    }
    return nil;
}

static void XHOpenEmulatorMenu(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        UIViewController *found = nil;
        for (UIWindow *window in [[UIApplication sharedApplication] windows]) {
            found = XHFindEmulationViewController(window.rootViewController);
            if (found) break;
        }
        if (!found) {
            XHLog(@"menu: GBAEmulationViewController not found");
            return;
        }
        if ([found respondsToSelector:@selector(controllerInputDidPressMenuButton:)]) {
            ((void (*)(id, SEL, id))objc_msgSend)(found, @selector(controllerInputDidPressMenuButton:), nil);
            XHLog(@"menu opened");
        } else {
            XHLog(@"menu: selector missing");
        }
    });
}

static void XHDeviceMatched(void *context, IOReturn result, void *sender, void *device) {
    if (result != 0 || !device || gDevice == device) return;

    int vendor = XHIntProperty(device, CFSTR("VendorID"));
    int product = XHIntProperty(device, CFSTR("ProductID"));
    if (vendor != 0x045E) return;

    IOReturn opened = gDeviceOpen(device, 0);
    XHLog([NSString stringWithFormat:@"device %04X:%04X open=0x%08X", vendor, product, opened]);
    if (opened != 0) {
        XHSetStatus([NSString stringWithFormat:@"Xbox HID: device open 0x%08X", opened]);
        return;
    }

    gDeviceSchedule(device, CFRunLoopGetMain(), kCFRunLoopCommonModes);
    gRegisterReport(device, gReport, sizeof(gReport), (void *)XHInputReport, NULL);
    gDevice = device;
    XHSetStatus([NSString stringWithFormat:@"Xbox HID: %04X:%04X ready", vendor, product]);
    XHLog(@"Xbox device ready");
}

static void XHDeviceRemoved(void *context, IOReturn result, void *sender, void *device) {
    if (device != gDevice) return;
    gDevice = NULL;
    gButtons = 0;
    XHUpdateGameInput();
    XHSetStatus(@"Xbox HID: disconnected");
    XHLog(@"Xbox device removed");
}

static void XHStart(void) {
    if (gStarted) return;
    gStarted = YES;

    void *iokit = dlopen("/System/Library/Frameworks/IOKit.framework/IOKit", RTLD_NOW);
    if (!iokit) {
        XHSetStatus(@"Xbox HID: IOKit failed");
        return;
    }

    gCreateManager = (XHCreateManager)dlsym(iokit, "IOHIDManagerCreate");
    gSetMatching = (XHSetMatching)dlsym(iokit, "IOHIDManagerSetDeviceMatching");
    gRegisterMatching = (XHRegisterMatching)dlsym(iokit, "IOHIDManagerRegisterDeviceMatchingCallback");
    gRegisterRemoval = (XHRegisterRemoval)dlsym(iokit, "IOHIDManagerRegisterDeviceRemovalCallback");
    gSchedule = (XHSchedule)dlsym(iokit, "IOHIDManagerScheduleWithRunLoop");
    gOpen = (XHOpen)dlsym(iokit, "IOHIDManagerOpen");
    gCopyDevices = (XHCopyDevices)dlsym(iokit, "IOHIDManagerCopyDevices");
    gDeviceOpen = (XHDeviceOpen)dlsym(iokit, "IOHIDDeviceOpen");
    gDeviceSchedule = (XHDeviceSchedule)dlsym(iokit, "IOHIDDeviceScheduleWithRunLoop");
    gRegisterReport = (XHRegisterReport)dlsym(iokit, "IOHIDDeviceRegisterInputReportCallback");
    gGetProperty = (XHGetProperty)dlsym(iokit, "IOHIDDeviceGetProperty");
    gSetReport = (XHDeviceSetReport)dlsym(iokit, "IOHIDDeviceSetReport");

    if (!gCreateManager || !gSetMatching || !gRegisterMatching || !gRegisterRemoval || !gSchedule ||
        !gOpen || !gCopyDevices || !gDeviceOpen || !gDeviceSchedule ||
        !gRegisterReport || !gGetProperty || !gSetReport) {
        XHSetStatus(@"Xbox HID: symbols missing");
        return;
    }

    gManager = gCreateManager(NULL, 0);
    if (!gManager) {
        XHSetStatus(@"Xbox HID: manager failed");
        return;
    }

    CFMutableDictionaryRef matching = CFDictionaryCreateMutable(NULL, 0,
        &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
    int page = 1, usage = 5;
    CFNumberRef pageRef = CFNumberCreate(NULL, kCFNumberIntType, &page);
    CFNumberRef usageRef = CFNumberCreate(NULL, kCFNumberIntType, &usage);
    CFDictionarySetValue(matching, CFSTR("DeviceUsagePage"), pageRef);
    CFDictionarySetValue(matching, CFSTR("DeviceUsage"), usageRef);
    gSetMatching(gManager, matching);
    CFRelease(pageRef);
    CFRelease(usageRef);
    CFRelease(matching);

    gRegisterMatching(gManager, (void *)XHDeviceMatched, NULL);
    gRegisterRemoval(gManager, (void *)XHDeviceRemoved, NULL);
    gSchedule(gManager, CFRunLoopGetMain(), kCFRunLoopCommonModes);
    IOReturn opened = gOpen(gManager, 0);
    XHLog([NSString stringWithFormat:@"manager open=0x%08X", opened]);
    if (opened != 0) {
        XHSetStatus([NSString stringWithFormat:@"Xbox HID: manager open 0x%08X", opened]);
        return;
    }

    XHSetStatus(@"Xbox HID: waiting");
    CFSetRef devices = gCopyDevices(gManager);
    if (devices) {
        CFIndex count = CFSetGetCount(devices);
        void **list = (void **)calloc((size_t)count, sizeof(void *));
        if (list) {
            CFSetGetValues(devices, (const void **)list);
            for (CFIndex i = 0; i < count; i++) XHDeviceMatched(NULL, 0, NULL, list[i]);
            free(list);
        }
        CFRelease(devices);
    }
}

static void XHUpdateGameInput(void) {
    static uint64_t previous = 0;
    uint64_t current = gButtons;
    uint64_t pressed = current & ~previous;
    uint64_t released = ~current & previous;
    previous = current;
    if (!pressed && !released) return;

    NSMutableSet *pressSet = [NSMutableSet set];
    NSMutableSet *releaseSet = [NSMutableSet set];
    for (int button = 0; button < 64; button++) {
        if (pressed & (1ULL << button)) [pressSet addObject:@(button)];
        if (released & (1ULL << button)) [releaseSet addObject:@(button)];
    }

    // Rumble feedback on every newly pressed action button.
    for (int button = 0; button < 64; button++) {
        if (pressed & (1ULL << button)) XHRumbleForButton((NSUInteger)button);
    }

    Class coreClass = objc_getClass("GBAEmulatorCore");
    if (!coreClass) return;
    id core = ((id (*)(id, SEL))objc_msgSend)(coreClass, @selector(sharedCore));
    if (!core) return;
    if ([pressSet count]) {
        ((void (*)(id, SEL, NSSet *))objc_msgSend)(core, @selector(pressButtons:), pressSet);
    }
    if ([releaseSet count]) {
        ((void (*)(id, SEL, NSSet *))objc_msgSend)(core, @selector(releaseButtons:), releaseSet);
    }
}

static void XHHookedUpdate(id self, SEL _cmd) {
    if (gOriginalUpdate) gOriginalUpdate(self, _cmd);
    if (!gStarted) XHStart();
    if (!gDevice) return;
    XHUpdateGameInput();
}

static BOOL XHInstallHook(void) {
    if (gOriginalUpdate) return YES;

    Class controllerClass = objc_getClass("GBAEmulationViewController");
    if (!controllerClass) {
        XHLog(@"GBAEmulationViewController missing");
        return NO;
    }

    Method method = class_getInstanceMethod(controllerClass, @selector(updateControllerInputs));
    if (!method) {
        XHLog(@"updateControllerInputs missing");
        return NO;
    }

    gOriginalUpdate = (void (*)(id, SEL))method_setImplementation(method, (IMP)XHHookedUpdate);
    XHLog(@"hook installed");
    XHSetStatus(@"Xbox HID: hook installed");
    return YES;
}

__attribute__((constructor))
static void XHInitialize(void) {
    @autoreleasepool {
        XHLog(@"dylib loaded");
        // Drop a file at this path with Filza to turn rumble off without
        // uninstalling the tweak. Absent file means rumble is enabled.
        gRumbleEnabled = ![[NSFileManager defaultManager]
            fileExistsAtPath:@"/var/mobile/Documents/XboxRumble.off"];
        XHLog([NSString stringWithFormat:@"rumble %@", gRumbleEnabled ? @"on" : @"off"]);
        [[NSString stringWithFormat:@"%@\n", [NSDate date]] writeToFile:@"/var/mobile/Documents/GBAXboxHID.loaded" atomically:YES encoding:NSUTF8StringEncoding error:NULL];

        NSString *bundle = [[NSBundle mainBundle] bundleIdentifier];
        if (![bundle isEqualToString:@"com.rileytestut.GBA4iOS"]) {
            XHLog([NSString stringWithFormat:@"wrong bundle: %@", bundle]);
            XHSetStatus([NSString stringWithFormat:@"Xbox HID: wrong bundle %@", bundle ?: @"(nil)"]);
            return;
        }

        if (XHInstallHook()) return;
        XHSetStatus(@"Xbox HID: waiting for app launch");

        [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationDidFinishLaunchingNotification
                                                        object:nil
                                                         queue:[NSOperationQueue mainQueue]
                                                    usingBlock:^(NSNotification *note) {
            XHInstallHook();
        }];
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{
            XHInstallHook();
        });
    }
}
