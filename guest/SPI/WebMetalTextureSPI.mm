// Texture SPI (AGXA10FamilyTexture on 21H461) whose A10 implementations answer a constant: the family has no sparse
// textures and no lossless compression.

#import "WebMetalSPI.h"
#import "../Resources/WebMetalTexture.h"

// The class adopts the driver's protocols; these categories implement the driver selectors they declare.
#pragma clang diagnostic ignored "-Wobjc-protocol-method-implementation"

@implementation AGXA10FamilyTexture (WebMetalSPI)

// -[AGXA10FamilyTexture compressionFeedback]: the constant 4.
- (NSInteger)compressionFeedback
{
    return 4;
}

// -[AGXA10FamilyTexture firstMipmapInTail]: the constant 0.
- (NSUInteger)firstMipmapInTail
{
    return 0;
}

// -[AGXA10FamilyTexture tailSize] and -tailSizeInBytes: the constant 0.
- (NSUInteger)tailSize
{
    return 0;
}

- (NSUInteger)tailSizeInBytes
{
    return 0;
}

// -[AGXA10FamilyTexture sparseSurfaceDefaultValue]: the constant 0.
- (NSUInteger)sparseSurfaceDefaultValue
{
    return 0;
}

// -[AGXA10FamilyTexture setSparseHeap:] returns at once.
- (void)setSparseHeap:(id)heap
{
}

@end
