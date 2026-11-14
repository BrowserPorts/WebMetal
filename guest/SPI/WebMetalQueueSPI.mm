// The command queue's GPU priorities (AGXA10FamilyCommandQueue and IOGPUMetalCommandQueue on 21H461).
//
// IOGPU keeps the priority and the background priority the kernel last applied (_priority and _backgroundPriority)
// and changes them through IOGPUCommandQueueSetPriorityAndBackground: IOGPUDeviceUserClient
// selector 27 with the queue's ID and the 32-bit priority and background priority, whose scalar output is the
// priority the kernel applied. The 21H461 kernel's handler finds the queue and calls its
// setter, which accepts priorities 0, 1, 2 and 4 as given, applies 5 (MTLGPUPriorityRealTime)
// only for a task entitled com.apple.private.agx.rt-priority-spi and 0 otherwise (logging that it does), refuses any
// other priority and every background priority but 2 and 3 with kIOReturnBadArgument, and changes the queue's
// scheduling. The plugin's queues are host queues over one WebGPU queue, where a priority changes nothing; the kernel's
// answer depends only on the arguments and the task's entitlements, so the plugin computes it here.

#import "WebMetalSPI.h"
#import "../Commands/WebMetalCommandState.h"

// The class adopts the driver's protocols; these categories implement the driver selectors they declare.
#pragma clang diagnostic ignored "-Wobjc-protocol-method-implementation"

namespace {

// IOGPU's validateGPUPriority: a priority above 5 is no MTLGPUPriority, and 3 is a background priority.
void validateGPUPriority(NSUInteger priority, bool background)
{
    if (priority > 5)
        MTLReportFailure(0, "validateGPUPriority", 122, @"priority (%d) is not a valid MTLGPUPriority", (int)priority);
    else if (priority == 3 && !background)
        MTLReportFailure(0, "validateGPUPriority", 119, @"priority (%d) is not valid for foreground", 3);
}

}  // namespace

@implementation AGXA10FamilyCommandQueue (WebMetalSPI)

// -[AGXA10FamilyCommandQueue resolveAndUpdateQueuePriority:]: on a customer build the
// priority as given, which the driver also keeps as its current priority (read by nothing the plugin reproduces). On
// an internal build the driver first applies AGX_FORCE_GPU_PRIORITY.
- (NSUInteger)resolveAndUpdateQueuePriority:(NSUInteger)priority
{
    if (webmetal::InternalBuild(self, _cmd))
        WMLoudMethod(self, _cmd, "on an internal build the A10X driver forces the priority from AGX_FORCE_GPU_PRIORITY "
                                 "(findEnvVarNum), which the plugin does not reproduce");
    return priority;
}

// -[IOGPUMetalCommandQueue _setGPUPriority:backgroundPriority:]: the kernel's answer, kept on
// success.
- (BOOL)_setGPUPriority:(NSUInteger)priority backgroundPriority:(NSUInteger)background
{
    const uint32_t requested = static_cast<uint32_t>(priority);
    uint32_t applied;
    if (requested < 3 || requested == 4)
        applied = requested;
    else if (requested == 5)
        applied = webmetal::TaskHasEntitlement("com.apple.private.agx.rt-priority-spi") ? 5 : 0;
    else
        return NO;
    if ((static_cast<uint32_t>(background) & ~1u) != 2)
        return NO;
    _gpuPriority = applied;
    _backgroundGPUPriority = background;
    return YES;
}

// -[AGXA10FamilyCommandQueue setGPUPriority:] resolves the priority and calls
// -[IOGPUMetalCommandQueue setGPUPriority:]: validate it for the foreground, then set it with
// the current background priority.
- (BOOL)setGPUPriority:(NSUInteger)priority
{
    const NSUInteger resolved = [self resolveAndUpdateQueuePriority:priority];
    validateGPUPriority(resolved, false);
    return [self _setGPUPriority:resolved backgroundPriority:_backgroundGPUPriority];
}

// -[AGXA10FamilyCommandQueue setGPUPriority:offset:] and -[IOGPUMetalCommandQueue
// setGPUPriority:offset:]: as -setGPUPriority:; IOGPU passes no offset to the kernel.
- (BOOL)setGPUPriority:(NSUInteger)priority offset:(uint16_t)offset
{
    const NSUInteger resolved = [self resolveAndUpdateQueuePriority:priority];
    validateGPUPriority(resolved, false);
    return [self _setGPUPriority:resolved backgroundPriority:_backgroundGPUPriority];
}

// -[IOGPUMetalCommandQueue setBackgroundGPUPriority:]: report a priority above 5, then set the
// background priority with the current priority.
- (BOOL)setBackgroundGPUPriority:(NSUInteger)priority
{
    if (priority > 5)
        MTLReportFailure(0, "validateGPUPriority", 122, @"priority (%d) is not a valid MTLGPUPriority", (int)priority);
    return [self _setGPUPriority:_gpuPriority backgroundPriority:priority];
}

// -[IOGPUMetalCommandQueue setBackgroundGPUPriority:offset:]: as -setBackgroundGPUPriority:.
- (BOOL)setBackgroundGPUPriority:(NSUInteger)priority offset:(uint16_t)offset
{
    if (priority > 5)
        MTLReportFailure(0, "validateGPUPriority", 122, @"priority (%d) is not a valid MTLGPUPriority", (int)priority);
    return [self _setGPUPriority:_gpuPriority backgroundPriority:priority];
}

// -[IOGPUMetalCommandQueue getGPUPriority].
- (NSUInteger)getGPUPriority
{
    return _gpuPriority;
}

// -[IOGPUMetalCommandQueue getBackgroundGPUPriority].
- (NSUInteger)getBackgroundGPUPriority
{
    return _backgroundGPUPriority;
}

// The A10 family's queues have no statistics counters: -[AGXA10FamilyCommandQueue availableCounters], -counterInfo,
// -getRequestedCounters and -subdivideCounterList:
// answer nil, -requestCounters: answers -1 and -setStatEnabled: returns at once.
- (NSArray *)availableCounters
{
    return nil;
}

- (NSDictionary *)counterInfo
{
    return nil;
}

- (NSArray *)getRequestedCounters
{
    return nil;
}

- (NSArray *)subdivideCounterList:(NSArray *)counters
{
    return nil;
}

- (int)requestCounters:(NSArray *)counters
{
    return -1;
}

- (void)setStatEnabled:(BOOL)enabled
{
}

@end
