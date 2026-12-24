#ifndef SWIFT_DEMANGLE_H
#define SWIFT_DEMANGLE_H

#include <stddef.h>

#if defined(__linux__) || defined(__APPLE__)

/// Writes the demangled form of `symbol` into `buffer`, as far as `capacity` bytes go and with no terminating zero,
/// and answers its length. 0 when `symbol` is no Swift name.
size_t swift_demangled_name(const char *_Nonnull symbol, char *_Nullable buffer, size_t capacity);

#endif

#endif
