#include "include/SwiftObjectCount.h"
#include <stddef.h>

#if defined(__APPLE__) || defined(__linux__)

#include <pthread.h>

// The Swift runtime calls each of these entry points through a variable that a tool may replace, and looks at the
// variables only while its switch is on. Nothing is replaced, and the switch stays off, until the first capture. This
// part is C because the runtime calls the replacements with C's calling convention and from inside a retain, where
// Swift code could itself retain.
typedef void *(*retain_function)(void *);
typedef void *(*retain_n_function)(void *, uint32_t);
typedef void (*release_function)(void *);
typedef void (*release_n_function)(void *, uint32_t);
typedef void *(*allocate_function)(const void *, size_t, size_t);

typedef struct {
    retain_function *retain;
    retain_n_function *retain_n;
    retain_function *try_retain;
    release_function *release;
    release_n_function *release_n;
    allocate_function *allocate;
    bool *enabled;
} entry_points;

#if defined(__APPLE__)

#include <dlfcn.h>

static entry_points find_entry_points(void) {
    entry_points found;
    found.retain = dlsym(RTLD_DEFAULT, "_swift_retain");
    found.retain_n = dlsym(RTLD_DEFAULT, "_swift_retain_n");
    found.try_retain = dlsym(RTLD_DEFAULT, "_swift_tryRetain");
    found.release = dlsym(RTLD_DEFAULT, "_swift_release");
    found.release_n = dlsym(RTLD_DEFAULT, "_swift_release_n");
    found.allocate = dlsym(RTLD_DEFAULT, "_swift_allocObject");
    found.enabled = dlsym(RTLD_DEFAULT, "_swift_enableSwizzlingOfAllocationAndRefCountingFunctions_forInstrumentsOnly");
    return found;
}

#else

// Weak, so that a runtime without them links and answers that it cannot count. `dlsym` would miss them in an
// executable with a static standard library.
extern retain_function _swift_retain __attribute__((weak));
extern retain_n_function _swift_retain_n __attribute__((weak));
extern retain_function _swift_tryRetain __attribute__((weak));
extern release_function _swift_release __attribute__((weak));
extern release_n_function _swift_release_n __attribute__((weak));
extern allocate_function _swift_allocObject __attribute__((weak));
extern bool _swift_enableSwizzlingOfAllocationAndRefCountingFunctions_forInstrumentsOnly __attribute__((weak));

static entry_points find_entry_points(void) {
    entry_points found;
    found.retain = &_swift_retain;
    found.retain_n = &_swift_retain_n;
    found.try_retain = &_swift_tryRetain;
    found.release = &_swift_release;
    found.release_n = &_swift_release_n;
    found.allocate = &_swift_allocObject;
    found.enabled = &_swift_enableSwizzlingOfAllocationAndRefCountingFunctions_forInstrumentsOnly;
    return found;
}

#endif

static uint64_t retains = 0;
static uint64_t releases = 0;
static uint64_t allocations = 0;

static retain_function original_retain;
static retain_n_function original_retain_n;
static retain_function original_try_retain;
static release_function original_release;
static release_n_function original_release_n;
static allocate_function original_allocate;

static bool available = false;
static pthread_once_t once = PTHREAD_ONCE_INIT;

static inline void add(uint64_t *counter, uint64_t amount) {
    __atomic_fetch_add(counter, amount, __ATOMIC_RELAXED);
}

// The runtime passes over a null pointer and one with its top bit set, which refer to no object.
static inline bool is_object(const void *pointer) {
    return (intptr_t)pointer > 0;
}

static void *counted_retain(void *object) {
    if (is_object(object)) add(&retains, 1);
    return original_retain(object);
}

static void *counted_retain_n(void *object, uint32_t amount) {
    if (is_object(object)) add(&retains, amount);
    return original_retain_n(object, amount);
}

static void *counted_try_retain(void *object) {
    void *result = original_try_retain(object);
    if (is_object(result)) add(&retains, 1);
    return result;
}

static void counted_release(void *object) {
    if (is_object(object)) add(&releases, 1);
    original_release(object);
}

static void counted_release_n(void *object, uint32_t amount) {
    if (is_object(object)) add(&releases, amount);
    original_release_n(object, amount);
}

static void *counted_allocate(const void *metadata, size_t size, size_t alignment_mask) {
    add(&allocations, 1);
    return original_allocate(metadata, size, alignment_mask);
}

static void start(void) {
    entry_points found = find_entry_points();
    if (!found.retain || !found.retain_n || !found.try_retain || !found.release || !found.release_n
        || !found.allocate || !found.enabled) return;
    // Every original is known before the first replacement is in place: another thread may call it at once.
    original_retain = *found.retain;
    original_retain_n = *found.retain_n;
    original_try_retain = *found.try_retain;
    original_release = *found.release;
    original_release_n = *found.release_n;
    original_allocate = *found.allocate;
    __atomic_store_n(found.retain, counted_retain, __ATOMIC_RELEASE);
    __atomic_store_n(found.retain_n, counted_retain_n, __ATOMIC_RELEASE);
    __atomic_store_n(found.try_retain, counted_try_retain, __ATOMIC_RELEASE);
    __atomic_store_n(found.release, counted_release, __ATOMIC_RELEASE);
    __atomic_store_n(found.release_n, counted_release_n, __ATOMIC_RELEASE);
    __atomic_store_n(found.allocate, counted_allocate, __ATOMIC_RELEASE);
    __atomic_store_n(found.enabled, true, __ATOMIC_RELEASE);
    available = true;
}

bool swift_object_count_capture(swift_object_count *count) {
    pthread_once(&once, start);
    if (!available) return false;
    count->retains = __atomic_load_n(&retains, __ATOMIC_RELAXED);
    count->releases = __atomic_load_n(&releases, __ATOMIC_RELAXED);
    count->allocations = __atomic_load_n(&allocations, __ATOMIC_RELAXED);
    return true;
}

#else

bool swift_object_count_capture(swift_object_count *count) {
    (void)count;
    return false;
}

#endif
