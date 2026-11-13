// Pipeline SPI answers (AGXA10FamilyComputePipeline and AGXA10FamilyRenderPipeline on 21H461): the constants the A10
// family's pipelines answer, since the family has no imageblocks (supportsImageBlocks is NO), mesh or object
// functions, or pipelines in resource tables.

#import "WebMetalSPI.h"

// The class adopts the driver's protocols; these categories implement the driver selectors they declare.
#pragma clang diagnostic ignored "-Wobjc-protocol-method-implementation"

@implementation WebMetalComputePipelineState (WebMetalSPI)

// -[AGXA10FamilyComputePipeline imageblockMemoryLengthForDimensions:]: the constant 0.
- (NSUInteger)imageblockMemoryLengthForDimensions:(MTLSize)dimensions
{
    return 0;
}

// -[AGXA10FamilyComputePipeline imageBlockMemoryLengthForDimensions:]: the constant 0.
- (NSUInteger)imageBlockMemoryLengthForDimensions:(MTLSize)dimensions
{
    return 0;
}

// -[AGXA10FamilyComputePipeline resourceIndex]: the constant 0.
- (NSUInteger)resourceIndex
{
    return 0;
}

@end

@implementation WebMetalRenderPipelineState (WebMetalSPI)

// -[AGXA10FamilyRenderPipeline imageblockSampleLength]: the constant 0.
- (NSUInteger)imageblockSampleLength
{
    return 0;
}

// -[AGXA10FamilyRenderPipeline imageBlockSampleLength]: the constant 0.
- (NSUInteger)imageBlockSampleLength
{
    return 0;
}

// -[AGXA10FamilyRenderPipeline imageblockMemoryLengthForDimensions:]: the constant 0.
- (NSUInteger)imageblockMemoryLengthForDimensions:(MTLSize)dimensions
{
    return 0;
}

// -[AGXA10FamilyRenderPipeline imageBlockMemoryLengthForDimensions:]: the constant 0.
- (NSUInteger)imageBlockMemoryLengthForDimensions:(MTLSize)dimensions
{
    return 0;
}

// -[AGXA10FamilyRenderPipeline staticThreadgroupMemoryLength]: the constant 0.
- (NSUInteger)staticThreadgroupMemoryLength
{
    return 0;
}

// -[AGXA10FamilyRenderPipeline objectThreadExecutionWidth]: the constant 32.
- (NSUInteger)objectThreadExecutionWidth
{
    return 32;
}

// -[AGXA10FamilyRenderPipeline meshThreadExecutionWidth]: the constant 32.
- (NSUInteger)meshThreadExecutionWidth
{
    return 32;
}

// -[AGXA10FamilyRenderPipeline resourceIndex]: the constant 0.
- (NSUInteger)resourceIndex
{
    return 0;
}

@end
