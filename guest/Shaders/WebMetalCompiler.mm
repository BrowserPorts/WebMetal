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
// A10X's compiler has, so that specialization requests are the A10X's, and function reflection, whose reply the host
// writes as MTLCompilerService writes it (ReflectFunction). Every other MTLCompiler method of 21H461 is a LOUD stub, so
// that a framework path that needs the back end reports instead of receiving nothing.

#import "WebMetalShaders.h"

#import <objc/message.h>
#import <objc/runtime.h>

#include <mach-o/dyld.h>

#include <cstring>

@interface WebMetalCompiler : NSObject {
@public
    __weak AGXA10FamilyDevice *_device;
}
- (uint64_t)compilerFlags;
@end

// The completion handler of MTLCompiler's reflection requests: the compiler's status (0 when the request succeeded), the
// reply's reflection data and the compiler's message (the block signature v32@?0Q8@"NSObject<OS_dispatch_data>"16@"NSString"24
// of -[_MTLFunction reflectionWithOptions:binaryArchives:]'s handler).
typedef void (^WebMetalReflectionHandler)(NSUInteger status, dispatch_data_t reflection, NSString *message);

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

namespace {

// -[_MTLFunctionInternal functionData] on 21H461: the function's MTLFunctionData (its AIR version at +0x28 and +0x2a,
// its language version at +0x2c and +0x2e).
// kFunctionDataTypes is provided by guest/Generated/WebMetalCompilerSelectors.inc.

// -[MTLCompiler validateLanguageAndAIRVersionForFunction:completionHandler:], which the
// reflection request runs first (compileFunctionRequestInternal:...): nil when the function's versions are
// ones 21H461 compiles, else the message the compiler's handler receives with status 2. Language versions 1.0-1.2,
// 2.0-2.6, 3.0 and 3.1 are accepted (the table accepts every 2.x up to 2.6); AIR versions 1.6, 1.8-1.11
// and 2.0-2.6. A bad AIR version is reported as such when the language version is accepted.
NSString *versionProblem(id self, SEL _cmd, id<MTLFunction> function)
{
    SEL selector = sel_registerName("functionData");
    Method method = class_getInstanceMethod(object_getClass(function), selector);
    if (!method || strcmp(method_getTypeEncoding(method), kFunctionDataTypes) != 0)
        WMLoudMethod(self, _cmd, "the function has no 21H461 -functionData, whose versions the compiler checks");
    using FunctionData = const uint8_t *(*)(id, SEL);
    const uint8_t *data = ((FunctionData)objc_msgSend)(function, selector);
    auto half = [data](size_t at) {
        uint16_t v;
        memcpy(&v, data + at, sizeof v);
        return static_cast<uint32_t>(v);
    };
    const uint32_t air = half(0x28) << 16 | half(0x2a);
    const uint32_t language = half(0x2c) << 16 | half(0x2e);
    const bool languageOk = (language >= 0x20000 && language - 0x20000 <= 6) || language == 0x30000 ||
                            language == 0x30001 || (language < 0x20000 && language - 0x10000 < 3);
    const bool airOk = air - 0x20000 < 7 || (air - 0x10006 <= 5 && air - 0x10006 != 1);
    if (languageOk && airOk)
        return nil;
    if (languageOk)
        return [NSString stringWithFormat:@"Function %@ has a deployment target (0x%08X) which is incompatible with "
                                          @"this OS (0x%08X).",
                                          function.name, air, 0x20006u];
    return [NSString stringWithFormat:@"Function %@ is using language version %u.%u which is incompatible with this OS.",
                                      function.name, half(0x2c), half(0x2e)];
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

// -[MTLCompiler reflectionWithFunction:options:completionHandler:]: not synchronous.
- (void)reflectionWithFunction:(id<MTLFunction>)function
                       options:(uint64_t)options
             completionHandler:(WebMetalReflectionHandler)handler
{
    [self reflectionWithFunction:function options:options sync:NO completionHandler:handler];
}

// -[MTLCompiler reflectionWithFunction:options:sync:completionHandler:]: no pipeline library.
- (void)reflectionWithFunction:(id<MTLFunction>)function
                       options:(uint64_t)options
                          sync:(BOOL)sync
             completionHandler:(WebMetalReflectionHandler)handler
{
    [self reflectionWithFunction:function options:options sync:sync pipelineLibrary:nil completionHandler:handler];
}

// -[MTLCompiler reflectionWithFunction:options:sync:pipelineLibrary:completionHandler:]: no binary
// archives.
- (void)reflectionWithFunction:(id<MTLFunction>)function
                       options:(uint64_t)options
                          sync:(BOOL)sync
               pipelineLibrary:(id)pipelineLibrary
             completionHandler:(WebMetalReflectionHandler)handler
{
    [self reflectionWithFunction:function
                         options:options
                            sync:sync
                 pipelineLibrary:pipelineLibrary
                  binaryArchives:nil
               completionHandler:handler];
}

// -[MTLCompiler reflectionWithFunction:options:sync:binaryArchives:completionHandler:]: no pipeline
// library.
- (void)reflectionWithFunction:(id<MTLFunction>)function
                       options:(uint64_t)options
                          sync:(BOOL)sync
                binaryArchives:(NSArray *)binaryArchives
             completionHandler:(WebMetalReflectionHandler)handler
{
    [self reflectionWithFunction:function
                         options:options
                            sync:sync
                 pipelineLibrary:nil
                  binaryArchives:binaryArchives
               completionHandler:handler];
}

// -[MTLCompiler reflectionWithFunction:options:sync:pipelineLibrary:binaryArchives:completionHandler:] (Metal
//) sends a reflection-only request for the function to MTLCompilerService, after looking for the reply in
// the binary archives and the pipeline library's cache. Its request's pipeline options are (options & 0x20200000) |
// 0x10003, which never include MTLPipelineOptionFailOnBinaryArchiveMiss, so the archives and the cache only decide where
// the reply comes from: what the handler receives is the service's reply, which the host writes (ReflectFunction,
// host/src/pipeline/function_reflection.rs), with status 0 and no message. A synchronous request runs the handler
// before it returns; an asynchronous one runs it on a queue, as the compiler's connection does.
- (void)reflectionWithFunction:(id<MTLFunction>)function
                       options:(uint64_t)options
                          sync:(BOOL)sync
               pipelineLibrary:(id)pipelineLibrary
                binaryArchives:(NSArray *)binaryArchives
             completionHandler:(WebMetalReflectionHandler)handler
{
    // The reply is the legacy reflection of MTLCompiler.framework 343.21, which Metal.framework 343.21 parses
    // (-[MTLFunctionReflectionInternal initWithDevice:reflectionData:functionType:options:]). Another
    // framework's reader expects another layout (this Mac's, for one, writes version 0x20001 with fields 343.21 has
    // not) and aborts on a layout it does not expect, so the request is refused under any other framework.
    if (NSVersionOfRunTimeLibrary("Metal") != (343 << 16 | 21 << 8))
        WMLoudMethod(self, _cmd, "the running Metal.framework is not 343.21 (21H461), whose reflection reader the host "
                                 "writes for");
    if (!function)
        WMLoudMethod(self, _cmd, "no function: the compiler service's reply to a request without one is not established");
    if (NSString *problem = versionProblem(self, _cmd, function)) {
        handler(2, nil, problem);
        return;
    }
    AGXA10FamilyDevice *device = _device;
    if (!device)
        WMLoudMethod(self, _cmd, "the compiler's device is gone");
    webmetal::Connection *connection = webmetal::DeviceConnection(device);
    webmetal::wire::ReflectFunction request;
    request.function = webmetal::FunctionHandle(device, self, _cmd, function);
    webmetal::wire::Reply<webmetal::wire::ReflectFunctionReply> reply;
    connection->Call(self, _cmd, request, &reply);
    if (!reply.ok)
        WMLoudMethod(self, _cmd, ("the host answered a reflection request with a failure Metal defines, which the "
                                  "compiler service's reply does not carry: " + reply.failure.message).c_str());
    dispatch_data_t data = dispatch_data_create(reply.value.reflection.data(), reply.value.reflection.size(), nullptr,
                                                DISPATCH_DATA_DESTRUCTOR_DEFAULT);
    if (sync) {
        handler(0, data, nil);
        return;
    }
    static dispatch_queue_t queue;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        queue = dispatch_queue_create("com.apple.WebMetal.reflection-completion", DISPATCH_QUEUE_SERIAL);
    });
    dispatch_async(queue, ^{
        handler(0, data, nil);
    });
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
            compiler->_device = self;
            objc_setAssociatedObject(self, &kKey, compiler, OBJC_ASSOCIATION_RETAIN);
        }
        return compiler;
    }
}

@end
