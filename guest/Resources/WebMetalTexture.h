// Textures (WebMetalTexture, standing in for AGXA10FamilyTexture): how the device and buffers create them.

#pragma once

#import "WebMetalResources.h"
#import "WebMetalTextureLayout.h"

@interface WebMetalTexture : _MTLResource <MTLTexture, MTLTextureSPI, MTLTextureImplementation, MTLResourceSPI>
@end

namespace webmetal {

// -[AGXA10FamilyDevice newTextureWithDescriptor:].
WebMetalTexture *NewDeviceTexture(WebMetalDevice *device, SEL _cmd, MTLTextureDescriptor *descriptor);

// -[AGXA10FamilyDevice newTextureWithDescriptor:iosurface:plane:] and its slice form.
WebMetalTexture *NewSurfaceTexture(WebMetalDevice *device, SEL _cmd, MTLTextureDescriptor *descriptor,
                                   IOSurfaceRef iosurface, NSUInteger plane, NSUInteger slice);

// -[AGXA10FamilyDevice newTextureWithBytesNoCopy:length:descriptor:deallocator:].
WebMetalTexture *NewNoCopyTexture(WebMetalDevice *device, SEL _cmd, void *bytes, NSUInteger length,
                                  MTLTextureDescriptor *descriptor, void (^deallocator)(void *pointer, NSUInteger length));

// -[AGXA10FamilyBuffer newTextureWithDescriptor:offset:bytesPerRow:] and
// -[IOGPUMetalBuffer newLinearTextureWithDescriptor:offset:bytesPerRow:bytesPerImage:] (IOGPU, linear).
WebMetalTexture *NewBufferTexture(WebMetalBuffer *buffer, SEL _cmd, MTLTextureDescriptor *descriptor, NSUInteger offset,
                                  NSUInteger bytesPerRow, bool linear, NSUInteger bytesPerImage);

// -[AGXA10FamilyHeap newTextureWithDescriptor:] and newTextureWithDescriptor:atOffset:
// (`placement`).
WebMetalTexture *NewHeapTexture(WebMetalHeap *heap, SEL _cmd, MTLTextureDescriptor *descriptor, bool placement,
                                NSUInteger offset);

// -[AGXA10FamilyDevice heapTextureSizeAndAlignWithDescriptor:]: {0, 0} for a descriptor
// Metal's validation refuses, else the AGX layout's size and alignment for a heap texture.
struct SizeAndAlign {
    uint64_t size;
    uint64_t align;
};
SizeAndAlign HeapTextureSizeAndAlign(WebMetalDevice *device, SEL _cmd, MTLTextureDescriptor *descriptor);

// The inputs of the AGX layout port: the descriptor fields its callers read, and the running system's values.
agx::DescriptorFields LayoutDescriptorFields(const wire::TextureDescriptor &d);
agx::SystemValues LayoutSystemValues();

// -[AGXA10FamilyDevice newTextureLayoutWithDescriptor:isHeapOrBufferBacked:]
// (WebMetalTextureLayoutObject.mm).
id NewTextureLayout(WebMetalDevice *device, SEL _cmd, MTLTextureDescriptor *descriptor, bool heapOrBufferBacked);

// The wire form of a texture descriptor: every field the schema carries, read with the descriptor's own getters.
wire::TextureDescriptor WireTextureDescriptor(id self, SEL _cmd, MTLTextureDescriptor *descriptor);

// A buffer's handle, CPU contents and resource state (WebMetalBuffer.mm).
uint64_t BufferHandle(WebMetalBuffer *buffer);
void *BufferContents(WebMetalBuffer *buffer);

}  // namespace webmetal
