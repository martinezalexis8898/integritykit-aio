/*
 * zygisk_mux.c - Freestanding Android Bionic Zygisk Multiplexer (v1.7.4)
 * Multiplexes HMA-OSS (system_server) + Play Integrity Fork (gms.unstable & vending ONLY)
 * inside a single Zygisk module directory with zero C++ STL dependencies,
 * strict companion/module-dir FD leak cleanup, and zero dlopen in non-target apps.
 */

#include <stdint.h>
#include <stdbool.h>
#include <stddef.h>

#if defined(__aarch64__)
#define ABI_SUBDIR "arm64-v8a"
#define BIONIC_RTLD_DEFAULT ((void *)0)
#define BIONIC_RTLD_NOW     0x00002
#define BIONIC_RTLD_LOCAL   0x00000
#elif defined(__arm__)
#define ABI_SUBDIR "armeabi-v7a"
#define BIONIC_RTLD_DEFAULT ((void *)(uintptr_t)0xffffffffu)
#define BIONIC_RTLD_NOW     0x00000
#define BIONIC_RTLD_LOCAL   0x00000
#else
#error "Unsupported ABI"
#endif

#define BIONIC_O_RDONLY  0
#define BIONIC_O_CLOEXEC 02000000
#define BIONIC_F_GETFD   1

/* Bionic libc / libdl imports */
extern int openat(int dirfd, const char *pathname, int flags, ...);
extern int fcntl(int fd, int cmd, ...);
extern int close(int fd);
extern int strcmp(const char *s1, const char *s2);
extern int snprintf(char *str, size_t size, const char *format, ...);
extern void *memset(void *s, int c, size_t n);
extern void *dlopen(const char *filename, int flags);
extern void *dlsym(void *handle, const char *symbol);
extern int dlclose(void *handle);
extern const char *dlerror(void);
extern int pthread_once(volatile int *once_control, void (*init_routine)(void));

typedef int (*log_print_fn)(int prio, const char *tag, const char *fmt, ...);

static void mux_log(const char *msg, const char *detail) {
    static log_print_fn log_fn = NULL;
    static bool resolved = false;
    if (!resolved) {
        resolved = true;
        log_fn = (log_print_fn)dlsym(BIONIC_RTLD_DEFAULT, "__android_log_print");
    }
    if (log_fn) {
        log_fn(4 /* ANDROID_LOG_INFO */, "ZygiskMux", "%s: %s", msg, detail ? detail : "(null)");
    }
}

/* Zygisk Option enum values from zygisk.hpp */
#define ZYGISK_OPT_FORCE_DENYLIST_UNMOUNT 0
#define ZYGISK_OPT_DLCLOSE_MODULE_LIBRARY 1

/* Android android_dlextinfo minimal ABI layout (API 21+) */
#define ANDROID_DLEXT_USE_LIBRARY_FD 0x10ULL

struct android_dlextinfo_min {
    uint64_t flags;
    void    *reserved_addr;
    size_t   reserved_size;
    int      relro_fd;
    int      library_fd;
    int64_t  library_fd_offset;
    void    *library_namespace;
};

typedef void *(*android_dlopen_ext_fn)(const char *filename, int flag, const struct android_dlextinfo_min *extinfo);

/* Exact ABI match to zygisk::AppSpecializeArgs (API v2/v3, no rlimits field) */
struct app_specialize_args_min {
    int32_t *uid;
    int32_t *gid;
    void   **gids;
    int32_t *runtime_flags;
    int32_t *mount_external;
    void   **se_info;
    void   **nice_name;
    void   **instruction_set;
    void   **app_data_dir;
};

/* Standard Android JNI function table offsets (unchanged API 1-36) */
typedef const char *(*jni_get_utf_fn)(void *env, void *jstr, uint8_t *isCopy);
typedef void (*jni_rel_utf_fn)(void *env, void *jstr, const char *utf);

static bool is_pif_target_process(void *env, struct app_specialize_args_min *args) {
    if (!env || !args || !args->nice_name || !(*args->nice_name)) return false;
    void **vtable = *(void ***)env;
    if (!vtable) return false;
    jni_get_utf_fn get_utf = (jni_get_utf_fn)vtable[169];
    jni_rel_utf_fn rel_utf = (jni_rel_utf_fn)vtable[170];
    if (!get_utf || !rel_utf) return false;

    void *jstr = *args->nice_name;
    const char *name = get_utf(env, jstr, NULL);
    if (!name) return false;
    bool match = (strcmp(name, "com.google.android.gms.unstable") == 0) ||
                 (strcmp(name, "com.android.vending") == 0);
    rel_utf(env, jstr, name);
    return match;
}

struct module_abi {
    long api_version;
    void *impl;
    void (*preAppSpecialize)(void *, void *);
    void (*postAppSpecialize)(void *, const void *);
    void (*preServerSpecialize)(void *, void *);
    void (*postServerSpecialize)(void *, const void *);
};

/* Exact ABI match to Zygisk API v2 api_table (matches PlayIntegrityFork v19 & HMA-OSS) */
struct api_table {
    void *impl;
    bool (*registerModule)(struct api_table *, struct module_abi *);
    void (*hookJniNativeMethods)(void *, const char *, void *, int);
    void (*pltHookRegister)(const char *, const char *, void *, void **);
    void (*pltHookExclude)(const char *, const char *);
    bool (*pltHookCommit)(void);
    int  (*connectCompanion)(void *);
    void (*setOption)(void *, int);
    int  (*getModuleDir)(void *);
    uint32_t (*getFlags)(void *);
};

typedef void (*zygisk_entry_fn)(struct api_table *, void *);
typedef void (*zygisk_companion_fn)(int);

struct child_slot {
    void *dl_handle;
    struct module_abi *abi;
    struct api_table wrapped_tbl;
    bool attempted;
    bool loaded;
    bool wants_dlclose;
};

static struct api_table *g_real_tbl = NULL;
static void *g_jni_env = NULL;
static struct child_slot g_hma = {0};
static struct child_slot g_pif = {0};

/* Track companion/moduleDir FDs opened during preSpecialize to prevent ZygiskNext #fd-leaking */
#define MAX_TRACKED_FDS 8
static int g_tracked_fds[MAX_TRACKED_FDS];
static int g_tracked_fd_count = 0;

static void track_fd(int fd) {
    if (fd >= 0 && g_tracked_fd_count < MAX_TRACKED_FDS) {
        g_tracked_fds[g_tracked_fd_count++] = fd;
    }
}

static void cleanup_tracked_fds(void) {
    for (int i = 0; i < g_tracked_fd_count; i++) {
        int fd = g_tracked_fds[i];
        if (fd >= 0 && fcntl(fd, BIONIC_F_GETFD) != -1) {
            close(fd);
        }
        g_tracked_fds[i] = -1;
    }
    g_tracked_fd_count = 0;
}

static int wrapped_connect_companion(void *impl) {
    if (!g_real_tbl || !g_real_tbl->connectCompanion) return -1;
    int fd = g_real_tbl->connectCompanion(impl);
    track_fd(fd);
    return fd;
}

static int wrapped_get_module_dir(void *impl) {
    if (!g_real_tbl || !g_real_tbl->getModuleDir) return -1;
    int fd = g_real_tbl->getModuleDir(impl);
    track_fd(fd);
    return fd;
}

static bool child_register_hma(struct api_table *tbl, struct module_abi *abi) {
    (void)tbl;
    g_hma.abi = abi;
    return true;
}

static bool child_register_pif(struct api_table *tbl, struct module_abi *abi) {
    (void)tbl;
    g_pif.abi = abi;
    return true;
}

static void maybe_forward_dlclose(void) {
    if (!g_real_tbl || !g_real_tbl->setOption) return;
    bool hma_ok = (!g_hma.loaded) || g_hma.wants_dlclose;
    bool pif_ok = (!g_pif.loaded) || g_pif.wants_dlclose;
    if (hma_ok && pif_ok) {
        g_real_tbl->setOption(g_real_tbl->impl, ZYGISK_OPT_DLCLOSE_MODULE_LIBRARY);
    }
}

static void child_set_option_hma(void *impl, int opt) {
    if (opt == ZYGISK_OPT_DLCLOSE_MODULE_LIBRARY) {
        g_hma.wants_dlclose = true;
        maybe_forward_dlclose();
        return;
    }
    if (g_real_tbl && g_real_tbl->setOption) {
        g_real_tbl->setOption(impl, opt);
    }
}

static void child_set_option_pif(void *impl, int opt) {
    if (opt == ZYGISK_OPT_DLCLOSE_MODULE_LIBRARY) {
        g_pif.wants_dlclose = true;
        maybe_forward_dlclose();
        return;
    }
    if (g_real_tbl && g_real_tbl->setOption) {
        g_real_tbl->setOption(impl, opt);
    }
}

static void *dlopen_from_dirfd(int dirfd, const char *relpath, bool verbose) {
    if (dirfd < 0) return NULL;
    int fd = openat(dirfd, relpath, BIONIC_O_RDONLY | BIONIC_O_CLOEXEC);
    if (fd < 0) {
        if (verbose) mux_log("openat failed", relpath);
        return NULL;
    }

    android_dlopen_ext_fn ext_fn = (android_dlopen_ext_fn)dlsym(BIONIC_RTLD_DEFAULT, "android_dlopen_ext");
    void *handle = NULL;
    if (ext_fn) {
        struct android_dlextinfo_min info;
        memset(&info, 0, sizeof(info));
        info.flags = ANDROID_DLEXT_USE_LIBRARY_FD;
        info.library_fd = fd;
        handle = ext_fn(relpath, BIONIC_RTLD_NOW | BIONIC_RTLD_LOCAL, &info);
        if (!handle && verbose) {
            mux_log("android_dlopen_ext failed", dlerror());
        }
    }
    if (!handle) {
        char fdpath[64];
        snprintf(fdpath, sizeof(fdpath), "/proc/self/fd/%d", fd);
        handle = dlopen(fdpath, BIONIC_RTLD_NOW | BIONIC_RTLD_LOCAL);
        if (!handle && verbose) {
            mux_log("dlopen(/proc/self/fd) failed", dlerror());
        }
    }
    close(fd);
    return handle;
}

static void ensure_child_loaded(
    struct child_slot *slot,
    const char *relpath,
    bool (*reg_fn)(struct api_table *, struct module_abi *),
    void (*opt_fn)(void *, int),
    bool verbose
) {
    if (slot->attempted || !g_real_tbl || !g_real_tbl->getModuleDir) return;
    slot->attempted = true;

    int dirfd = g_real_tbl->getModuleDir(g_real_tbl->impl);
    if (dirfd < 0) {
        if (verbose) mux_log("getModuleDir failed", relpath);
        return;
    }

    void *h = dlopen_from_dirfd(dirfd, relpath, verbose);
    close(dirfd);
    if (!h) return;

    zygisk_entry_fn entry = (zygisk_entry_fn)dlsym(h, "zygisk_module_entry");
    if (!entry) {
        if (verbose) mux_log("dlsym zygisk_module_entry failed", dlerror());
        dlclose(h);
        return;
    }

    slot->dl_handle = h;
    slot->wrapped_tbl = *g_real_tbl;
    slot->wrapped_tbl.registerModule = reg_fn;
    slot->wrapped_tbl.setOption = opt_fn;
    slot->wrapped_tbl.connectCompanion = wrapped_connect_companion;
    slot->wrapped_tbl.getModuleDir = wrapped_get_module_dir;

    entry(&slot->wrapped_tbl, g_jni_env);
    if (slot->abi != NULL) {
        slot->loaded = true;
        if (verbose) mux_log("child loaded OK", relpath);
    } else {
        if (verbose) mux_log("child did not registerModule", relpath);
        dlclose(h);
        slot->dl_handle = NULL;
    }
}

static void mux_preAppSpecialize(void *impl, void *args) {
    (void)impl;
    if (!is_pif_target_process(g_jni_env, (struct app_specialize_args_min *)args)) {
        maybe_forward_dlclose();
        return;
    }
    ensure_child_loaded(&g_pif, "lib_mux/" ABI_SUBDIR "/lib_pif.so", child_register_pif, child_set_option_pif, false);
    if (g_pif.loaded && g_pif.abi && g_pif.abi->preAppSpecialize) {
        g_pif.abi->preAppSpecialize(g_pif.abi->impl, args);
    } else {
        maybe_forward_dlclose();
    }
    cleanup_tracked_fds();
}

static void mux_postAppSpecialize(void *impl, const void *args) {
    (void)impl;
    if (g_pif.loaded && g_pif.abi && g_pif.abi->postAppSpecialize) {
        g_pif.abi->postAppSpecialize(g_pif.abi->impl, args);
    }
    cleanup_tracked_fds();
}

static void mux_preServerSpecialize(void *impl, void *args) {
    (void)impl;
    ensure_child_loaded(&g_hma, "lib_mux/" ABI_SUBDIR "/lib_hma.so", child_register_hma, child_set_option_hma, true);
    if (g_hma.loaded && g_hma.abi && g_hma.abi->preServerSpecialize) {
        g_hma.abi->preServerSpecialize(g_hma.abi->impl, args);
    } else {
        maybe_forward_dlclose();
    }
    cleanup_tracked_fds();
}

static void mux_postServerSpecialize(void *impl, const void *args) {
    (void)impl;
    if (g_hma.loaded && g_hma.abi && g_hma.abi->postServerSpecialize) {
        g_hma.abi->postServerSpecialize(g_hma.abi->impl, args);
    }
    cleanup_tracked_fds();
}

static int g_mux_dummy_impl = 1;

static struct module_abi g_mux_abi = {
    .api_version = 2,
    .impl = &g_mux_dummy_impl,
    .preAppSpecialize = mux_preAppSpecialize,
    .postAppSpecialize = mux_postAppSpecialize,
    .preServerSpecialize = mux_preServerSpecialize,
    .postServerSpecialize = mux_postServerSpecialize,
};

__attribute__((visibility("default")))
void zygisk_module_entry(struct api_table *table, void *env) {
    if (!table || !table->registerModule) return;
    g_real_tbl = table;
    g_jni_env = env;
    bool ok = table->registerModule(table, &g_mux_abi);
    if (!ok) mux_log("registerModule failed", ABI_SUBDIR);
}

static volatile int g_comp_once = 0;
static void *g_comp_handle = NULL;
static zygisk_companion_fn g_comp_fn = NULL;

static void init_companion(void) {
    const char *path = "/data/adb/modules/vn_banking_hide_aio/lib_mux/" ABI_SUBDIR "/lib_pif.so";
    g_comp_handle = dlopen(path, BIONIC_RTLD_NOW | BIONIC_RTLD_LOCAL);
    if (g_comp_handle) {
        g_comp_fn = (zygisk_companion_fn)dlsym(g_comp_handle, "zygisk_companion_entry");
    } else {
        mux_log("companion dlopen failed", dlerror());
    }
}

__attribute__((visibility("default")))
void zygisk_companion_entry(int client) {
    pthread_once(&g_comp_once, init_companion);
    if (g_comp_fn) {
        g_comp_fn(client);
    } else if (client >= 0) {
        close(client);
    }
}
