#ifndef C_TYPE_METADATA_H
#define C_TYPE_METADATA_H

#include <stddef.h>

#define CTM_SWIFT_NAME(name) __attribute__((swift_name(#name)))

// Loads the type context descriptor an indirect type metadata record points at, authenticated on arm64e.
extern const void * _Nullable swt_loadTypeDescriptor(const void * _Nonnull slot)
    CTM_SWIFT_NAME(swt_loadTypeDescriptor(indirectSlot:));

// Calls a type's metadata access function at a raw address with the Swift calling convention, for complete metadata.
extern const void * _Nullable swt_callMetadataAccess(const void * _Nonnull function)
    CTM_SWIFT_NAME(swt_callMetadataAccess(function:));

#endif
