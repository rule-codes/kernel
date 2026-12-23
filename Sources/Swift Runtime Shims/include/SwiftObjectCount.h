#ifndef SWIFT_OBJECT_COUNT_H
#define SWIFT_OBJECT_COUNT_H

#include <stdbool.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

/// The calls the Swift runtime took since counting started, of all threads together.
typedef struct {
    uint64_t retains;
    uint64_t releases;
    uint64_t allocations;
} swift_object_count;

/// Writes the count so far. The first call starts the counting. False when this runtime gives no way to count.
bool swift_object_count_capture(swift_object_count *_Nonnull count);

#ifdef __cplusplus
}
#endif

#endif
