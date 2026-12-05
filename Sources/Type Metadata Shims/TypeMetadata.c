#include "CTypeMetadata.h"

#include <stdint.h>
#include <string.h>

// The Swift ABI's records of the types an image declares, read as the runtime lays them out.

#if defined(__PTRAUTH_INTRINSICS__)
#include <ptrauth.h>
#define CTM_PTRAUTH_SWIFT_TYPE_DESCRIPTOR \
    __ptrauth(ptrauth_key_process_independent_data, 1, 0xae86)
#else
#define CTM_PTRAUTH_SWIFT_TYPE_DESCRIPTOR
#endif

// A relative pointer: a 32-bit offset from its own address, whose low bits under `mask` hold flags. Zero is null.
static const void *_Nullable ctm_relative(const int32_t *_Nonnull field, int32_t mask) {
    int32_t offset = *field & ~mask;
    if (offset == 0) {
        return NULL;
    }
    return (const void *)((uintptr_t)field + (uintptr_t)(intptr_t)offset);
}

struct ctm_metadata_response {
    void *_Nullable value;
    size_t state;
};

typedef __attribute__((swiftcall)) struct ctm_metadata_response ctm_metadata_access(size_t);

// The head of a type context descriptor: its flags, its parent, its name and its metadata access function.
struct ctm_type_context_descriptor {
    uint32_t flags;
    int32_t parent;
    int32_t name;
    int32_t metadata_access;
};

static ctm_metadata_access *_Nullable ctm_metadata_access_of(
    const struct ctm_type_context_descriptor *_Nonnull descriptor) {
#if defined(__wasm32__)
    // WebAssembly stores the function's address itself.
    _Static_assert(sizeof(ctm_metadata_access *) == sizeof(int32_t), "a function pointer is 32-bit here");
    return (ctm_metadata_access *)(uintptr_t)(uint32_t)descriptor->metadata_access;
#else
    void *result = (void *)ctm_relative(&descriptor->metadata_access, 0);
#if defined(__PTRAUTH_INTRINSICS__)
    if (result) {
        result = ptrauth_strip(result, ptrauth_key_function_pointer);
        result = ptrauth_sign_unauthenticated(result, ptrauth_key_function_pointer, 0);
    }
#endif
    return (ctm_metadata_access *)result;
#endif
}

// A type metadata record: a relative pointer whose two low bits say what it points at.
static const struct ctm_type_context_descriptor *_Nullable ctm_context_descriptor(
    const int32_t *_Nonnull record) {
    const void *target = ctm_relative(record, 3);
    switch (*record & 3) {
    case 0:
        return (const struct ctm_type_context_descriptor *)target;
    case 1:
        if (target) {
            return *(const struct ctm_type_context_descriptor *
                CTM_PTRAUTH_SWIFT_TYPE_DESCRIPTOR const *)target;
        }
        return NULL;
    default:
        return NULL;
    }
}

const size_t SWTTypeMetadataRecordByteCount = sizeof(int32_t);

const void *swt_getTypeFromTypeMetadataRecord(
    const void *recordAddress, const char *nameSubstring) {
    const struct ctm_type_context_descriptor *descriptor =
        ctm_context_descriptor((const int32_t *)recordAddress);
    if (!descriptor) {
        return NULL;
    }
    // A generic type has no metadata without its arguments.
    if ((descriptor->flags & 0x80u) != 0) {
        return NULL;
    }

    const char *name = (const char *)ctm_relative(&descriptor->name, 0);
    if (!name || !strstr(name, nameSubstring)) {
        return NULL;
    }

    ctm_metadata_access *access = ctm_metadata_access_of(descriptor);
    if (!access) {
        return NULL;
    }
    return access(0xFF).value;
}
