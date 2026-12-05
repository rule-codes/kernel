#include "CTypeMetadata.h"

#include <stdint.h>

// What Swift cannot do with a type metadata record: an authenticated load and a swiftcall through a raw address.

#if defined(__PTRAUTH_INTRINSICS__)
#include <ptrauth.h>
#define CTM_PTRAUTH_SWIFT_TYPE_DESCRIPTOR \
    __ptrauth(ptrauth_key_process_independent_data, 1, 0xae86)
#else
#define CTM_PTRAUTH_SWIFT_TYPE_DESCRIPTOR
#endif

const void *swt_loadTypeDescriptor(const void *slot) {
    return *(const void *CTM_PTRAUTH_SWIFT_TYPE_DESCRIPTOR const *)slot;
}

struct ctm_metadata_response {
    void *_Nullable value;
    size_t state;
};

typedef __attribute__((swiftcall)) struct ctm_metadata_response ctm_metadata_access(size_t);

const void *swt_callMetadataAccess(const void *function) {
    void *address = (void *)function;
#if defined(__PTRAUTH_INTRINSICS__)
    address = ptrauth_strip(address, ptrauth_key_function_pointer);
    address = ptrauth_sign_unauthenticated(address, ptrauth_key_function_pointer, 0);
#endif
    return ((ctm_metadata_access *)address)(0xFF).value;
}
