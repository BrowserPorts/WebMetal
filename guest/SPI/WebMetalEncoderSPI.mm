// Encoder SPI (AGXA10FamilyBlitContext, ComputeContext, RenderContext and ThreadedRenderPass on 21H461) whose A10
// implementations do nothing or answer a constant.

#import "WebMetalSPI.h"

// The class adopts the driver's protocols; these categories implement the driver selectors they declare.
#pragma clang diagnostic ignored "-Wobjc-protocol-method-implementation"

@implementation WebMetalBlitCommandEncoder (WebMetalSPI)

// -[AGXA10FamilyBlitContext commandBatchIdOffset]: the constant 0.
- (uint32_t)commandBatchIdOffset
{
    return 0;
}

@end

@implementation WebMetalComputeCommandEncoder (WebMetalSPI)

// -[AGXA10FamilyComputeContext commandBatchIdOffset]: the constant 0.
- (uint32_t)commandBatchIdOffset
{
    return 0;
}

// -[AGXA10FamilyComputeContext nextVirtualSubstream]: the constant ~0.
- (NSUInteger)nextVirtualSubstream
{
    return ~NSUInteger(0);
}

// -[AGXA10FamilyComputeContext parallelExecution]: the constant NO; -setParallelExecution:
// returns at once.
- (BOOL)parallelExecution
{
    return NO;
}

- (void)setParallelExecution:(BOOL)parallel
{
}

// -[AGXA10FamilyComputeContext dispatchWaitFlush], -dispatchFlushInvalidate, -dispatchFlushOnly,
// -dispatchInvalidateOnly and -dispatchFenceOnly return at once.
- (void)dispatchWaitFlush
{
}

- (void)dispatchFlushInvalidate
{
}

- (void)dispatchFlushOnly
{
}

- (void)dispatchInvalidateOnly
{
}

- (void)dispatchFenceOnly
{
}

@end

@implementation WebMetalRenderCommandEncoder (WebMetalSPI)

// -[AGXA10FamilyRenderContext useComputePipelineState:] and -useComputePipelineStates:count: (AGXMetalA10,
//) return at once.
- (void)useComputePipelineState:(id<MTLComputePipelineState>)pipeline
{
}

- (void)useComputePipelineStates:(const id<MTLComputePipelineState> __unsafe_unretained *)pipelines
                           count:(NSUInteger)count
{
}

@end

@implementation WebMetalParallelRenderCommandEncoder (WebMetalSPI)

// -[AGXA10FamilyThreadedRenderPass filterCounterRangeWithFirstBatch:lastBatch:filterIndex:]
// returns at once.
- (void)filterCounterRangeWithFirstBatch:(uint32_t)first lastBatch:(uint32_t)last filterIndex:(uint32_t)index
{
}

// -[AGXA10FamilyThreadedRenderPass setMTLCounterSampleLocationWithBuffer:startIndex:endIndex:] (AGXMetalA10
//): the constant NO.
- (BOOL)setMTLCounterSampleLocationWithBuffer:(id)buffer startIndex:(uint32_t)start endIndex:(uint32_t)end
{
    return NO;
}

@end
