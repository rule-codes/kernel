#include "include/SwiftDemangle.h"

#if defined(__linux__) || defined(__APPLE__)

#include <stdint.h>
#include <stdlib.h>
#include <string.h>

// The Swift runtime's own entry point, declared in no header of the toolchain.
extern char *swift_demangle(const char *name, size_t length, char *buffer, size_t *size, uint32_t flags);

size_t swift_demangled_name(const char *symbol, char *buffer, size_t capacity) {
    char *name = swift_demangle(symbol, strlen(symbol), NULL, NULL, 0);
    if (name == NULL) return 0;
    size_t length = strlen(name);
    if (buffer != NULL) memcpy(buffer, name, length < capacity ? length : capacity);
    free(name);
    return length;
}

#endif
