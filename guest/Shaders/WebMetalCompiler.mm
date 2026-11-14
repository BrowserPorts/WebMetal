// The device's compiler object (-[AGXA10FamilyDevice compiler]).
//
// On 21H461 the A10X driver answers the Metal.framework MTLCompiler that -[AGXA10FamilyDevice setupCompiler:]
// binds to the AGX back end (AGXCompilerCore, in MTLCompilerService) with compiler flags 0x21c
// (the call). Metal.framework sends it the back-end requests: pipeline and visible-function compiles,
// function reflection (-[_MTLFunction reflectionWithOptions:binaryArchives:], which
// newArgumentEncoderWithBufferIndex: uses), binary-archive and dynamic-library serialization, and the shader-cache
// queries of _MTLDevice. Function specialization reads only its flags (-[_MTLFunctionInternal
// newSpecializedFunctionWithDescriptor:destinationArchive:functionCache:sync:completionHandler:]:
// compilerFlags & 0x80) and runs in MTLCompilerService itself.
//
// WebMetal has no back end in the guest: the host compiles AIR. The device's compiler object answers the flags the
// A10X's compiler has, so that specialization requests are the A10X's, and every other MTLCompiler method of 21H461 is a
// LOUD stub, so that a framework path that needs the back end reports instead of receiving nothing.

#import "WebMetalShaders.h"

#import <objc/runtime.h>

@interface WebMetalCompiler : NSObject
- (uint64_t)compilerFlags;
@end

// Metal.framework's MTLTargetDeviceArchitecture setters (21H461: setCpuType: v20@0:8I16, setSubType: v20@0:8I16,
// setDriverVersion: v24@0:8Q16, setVersion: v20@0:8{MTLTargetDeviceArchVersion=SCC}16).
struct WebMetalTargetDeviceArchVersion {
    uint16_t major;
    uint8_t minor;
    uint8_t patch;
};

@protocol WebMetalTargetDeviceArchitecture
- (void)setCpuType:(uint32_t)type;
- (void)setSubType:(uint32_t)type;
- (void)setDriverVersion:(uint64_t)version;
- (void)setVersion:(WebMetalTargetDeviceArchVersion)version;
@end

namespace {

// Metal.framework's MTLCompiler stub selectors and -[_MTLFunctionInternal functionData] encoding,
// generated from the user's target root into guest/Generated/WebMetalCompilerSelectors.inc.
#include "WebMetalCompilerSelectors.inc"

void installStubs()
{
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        Class cls = [WebMetalCompiler class];
        for (const CompilerSelector &s : kCompilerSelectors) {
            if (!class_addMethod(cls, sel_registerName(s.name), (IMP)WMLoudStub, s.types))
                WMReport("WebMetalCompiler", (std::string("refused: a stub for -") + s.name + " cannot be added").c_str());
        }
    });
}

}  // namespace

namespace webmetal {

namespace {

const char kDebugInfoKey = 0;

}  // namespace

bool ShaderDebugInfoCaching(AGXA10FamilyDevice *device)
{
    return [objc_getAssociatedObject(device, &kDebugInfoKey) boolValue];
}

void SetShaderDebugInfoCaching(AGXA10FamilyDevice *device, bool caching)
{
    objc_setAssociatedObject(device, &kDebugInfoKey, @(caching), OBJC_ASSOCIATION_RETAIN);
}

}  // namespace webmetal

@implementation WebMetalCompiler

// -[MTLCompiler compilerFlags] answers the flags it was created with: 0x21c for the A10X's.
- (uint64_t)compilerFlags
{
    return 0x21c;
}

@end

@implementation AGXA10FamilyDevice (WebMetalCompiler)

// -[AGXA10FamilyDevice targetDeviceArchitecture]: a new MTLTargetDeviceArchitecture with CPU
// type 0x1000013 and the subtype, driver version and version setupCompiler: recorded for the device's architecture.
// AGXA10XDevice's initializer passes architecture 0x10007; setupCompiler: maps it to the
// subtype 0x61 (its tables, entry 3) and the compiler name "g9g", and records driver
// version 2 and version 2.
- (id)targetDeviceArchitecture
{
    id<WebMetalTargetDeviceArchitecture> architecture = [objc_getClass("MTLTargetDeviceArchitecture") new];
    if (!architecture)
        WMLoudMethod(self, _cmd, "the running Metal.framework has no MTLTargetDeviceArchitecture");
    [architecture setCpuType:0x1000013];
    [architecture setSubType:0x61];
    [architecture setDriverVersion:2];
    [architecture setVersion:WebMetalTargetDeviceArchVersion{2, 0, 0}];
    return architecture;
}

// -[AGXA10FamilyDevice shaderDebugInfoCaching] and setShaderDebugInfoCaching:
// read and write a flag of the driver's device, which its initializer clears. The driver's back-end
// requests carry it (createComputeProgramVariant); the host keeps no shader debug information, so pipeline
// creation with it set is LOUD (WebMetalDeviceShaders.mm).
- (BOOL)shaderDebugInfoCaching
{
    return webmetal::ShaderDebugInfoCaching(self);
}

- (void)setShaderDebugInfoCaching:(BOOL)caching
{
    webmetal::SetShaderDebugInfoCaching(self, caching);
}

// -[AGXA10FamilyDevice compiler]: the device's one compiler object.
- (id)compiler
{
    installStubs();
    static const char kKey = 0;
    @synchronized(self) {
        WebMetalCompiler *compiler = objc_getAssociatedObject(self, &kKey);
        if (!compiler) {
            compiler = [WebMetalCompiler new];
            objc_setAssociatedObject(self, &kKey, compiler, OBJC_ASSOCIATION_RETAIN);
        }
        return compiler;
    }
}

@end
