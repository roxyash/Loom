#include <vulkan/vulkan.h>
#include <vulkan/vk_layer.h>

#include <atomic>
#include <csignal>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <ctime>
#include <dirent.h>
#include <dlfcn.h>
#include <elf.h>
#include <fcntl.h>
#include <linux/perf_event.h>
#include <map>
#include <pthread.h>
#include <mutex>
#include <string>
#include <sys/auxv.h>
#include <sys/mman.h>
#include <sys/resource.h>
#include <sys/stat.h>
#include <sys/syscall.h>
#include <unistd.h>
#include <vector>

#define EXPORT extern "C" __attribute__((visibility("default")))

namespace {

struct Mark {
    long long wall, main, process, presented;
};

struct Counts {
    long long user = 0, all = 0, cycles = 0;
};

struct Thread {
    std::string name;
    long long time;
    Counts counts;
};

struct Counters {
    int user = -1, all = -1, cycles = -1;
};

std::mutex lock;
std::map<void *, PFN_vkGetInstanceProcAddr> instances;
struct Device {
    PFN_vkGetDeviceProcAddr next;
    PFN_vkQueuePresentKHR present;
    PFN_vkQueueWaitIdle waitIdle;
};
std::map<void *, Device> devices;
std::vector<Mark> marks;
std::vector<rusage> usages;
std::vector<long long> presents;
std::mutex shown;
std::map<int, Thread> before, after, exited;
std::map<int, std::string> origins;
std::mutex exits;
std::map<int, Counters> counters;
std::atomic<long long> presented = 0;
long long frames = 0, presentedInside = 0;

void *key(void *handle) { return *static_cast<void **>(handle); }

long long now(clockid_t clock) {
    timespec time {};
    clock_gettime(clock, &time);
    return time.tv_sec * 1000000000LL + time.tv_nsec;
}

long long setting(const char *name) {
    const char *value = getenv(name);
    return value ? atoll(value) : 0;
}

clockid_t mainClock() { return (~static_cast<clockid_t>(getpid()) << 3) | 6; }

int counter(unsigned long long event, bool userOnly) {
    perf_event_attr wanted {};
    wanted.type = PERF_TYPE_HARDWARE;
    wanted.size = sizeof wanted;
    wanted.config = event;
    wanted.exclude_kernel = userOnly;
    wanted.exclude_hv = 1;
    return static_cast<int>(syscall(SYS_perf_event_open, &wanted, 0, -1, -1, PERF_FLAG_FD_CLOEXEC));
}

void openCounters() {
    Counters made { counter(PERF_COUNT_HW_INSTRUCTIONS, true), counter(PERF_COUNT_HW_INSTRUCTIONS, false), counter(PERF_COUNT_HW_CPU_CYCLES, false) };
    std::lock_guard guard(exits);
    counters[static_cast<int>(syscall(SYS_gettid))] = made;
}

long long value(int file) {
    long long found = 0;
    return file >= 0 && read(file, &found, sizeof found) == sizeof found ? found : 0;
}

Counts counts(int id) {
    auto found = counters.find(id);
    return found == counters.end() ? Counts {} : Counts { value(found->second.user), value(found->second.all), value(found->second.cycles) };
}

std::map<int, Thread> threads() {
    std::lock_guard guard(exits);
    std::map<int, Thread> found;
    DIR *folder = opendir("/proc/self/task");
    while (dirent *entry = folder ? readdir(folder) : nullptr) {
        int id = atoi(entry->d_name);
        if (!id) continue;
        char path[64], name[32] = "";
        snprintf(path, sizeof path, "/proc/self/task/%d/comm", id);
        if (FILE *file = fopen(path, "r")) {
            if (fgets(name, sizeof name, file)) name[strcspn(name, "\n")] = 0;
            fclose(file);
        }
        found[id] = { name, now((~static_cast<clockid_t>(id) << 3) | 6), counts(id) };
    }
    if (folder) closedir(folder);
    return found;
}

void remember(void *) {
    char name[32] = "";
    pthread_getname_np(pthread_self(), name, sizeof name);
    const int id = static_cast<int>(syscall(SYS_gettid));
    std::lock_guard guard(exits);
    exited[id] = { name, now(CLOCK_THREAD_CPUTIME_ID), counts(id) };
    auto found = counters.find(id);
    if (found == counters.end()) return;
    for (int file : { found->second.user, found->second.all, found->second.cycles }) if (file >= 0) close(file);
    counters.erase(found);
}

struct Start {
    void *(*body)(void *);
    void *argument;
};

void *begin(void *pointer) {
    Start start = *static_cast<Start *>(pointer);
    delete static_cast<Start *>(pointer);
    void *result;
    openCounters();
    Dl_info info {};
    if (dladdr(reinterpret_cast<void *>(start.body), &info) && info.dli_fname) {
        const char *name = strrchr(info.dli_fname, '/');
        std::lock_guard guard(exits);
        origins[static_cast<int>(syscall(SYS_gettid))] = name ? name + 1 : info.dli_fname;
    }
    pthread_cleanup_push(remember, nullptr);
    result = start.body(start.argument);
    pthread_cleanup_pop(1);
    return result;
}

long long reading(const char *file, const char *name) {
    char line[160];
    long long value = 0;
    FILE *source = fopen(file, "r");
    while (source && fgets(line, sizeof line, source)) {
        if (!strncmp(line, name, strlen(name))) value = atoll(line + strlen(name));
    }
    if (source) fclose(source);
    return value;
}

long long peakBefore = 0;

void forgetPeak() {
    peakBefore = reading("/proc/self/status", "VmHWM:");
    if (FILE *file = fopen("/proc/self/clear_refs", "w")) {
        fputs("5", file);
        fclose(file);
    }
}

void write() {
    const char *path = getenv("FRAME_METER_OUT");
    if (!path) return;
    FILE *file = fopen(path, "w");
    if (!file) return;
    fprintf(file, "{\"memory\":{\"before\":%lld,\"peak\":%lld,\"anonymous\":%lld,\"private\":%lld},", peakBefore, reading("/proc/self/status", "VmHWM:"),
        reading("/proc/self/status", "RssAnon:"), reading("/proc/self/smaps_rollup", "Private_Dirty:"));
    fprintf(file, "\"presented\":%lld,\"pid\":%d,\"threads\":[", presentedInside, getpid());
    bool first = true;
    for (auto &[id, thread] : after) {
        auto old = before.find(id);
        const Counts past = old == before.end() ? Counts {} : old->second.counts;
        fprintf(file, "%s{\"id\":%d,\"name\":\"%s\",\"origin\":\"%s\",\"ns\":%lld,\"user\":%lld,\"all\":%lld,\"cycles\":%lld}", first ? "" : ",", id, thread.name.c_str(), origins[id].c_str(), thread.time - (old == before.end() ? 0 : old->second.time),
            thread.counts.user - past.user, thread.counts.all - past.all, thread.counts.cycles - past.cycles);
        first = false;
    }
    fprintf(file, "],\"marks\":[");
    for (size_t i = 0; i < marks.size(); i++) fprintf(file, "%s[%lld,%lld,%lld,%lld]", i ? "," : "", marks[i].wall, marks[i].main, marks[i].process, marks[i].presented);
    fprintf(file, "],\"usage\":[");
    for (size_t i = 0; i < usages.size(); i++) {
        const auto &u = usages[i];
        fprintf(file, "%s[%lld,%lld,%ld,%ld,%ld,%ld]", i ? "," : "", u.ru_utime.tv_sec * 1000000LL + u.ru_utime.tv_usec, u.ru_stime.tv_sec * 1000000LL + u.ru_stime.tv_usec, u.ru_minflt, u.ru_majflt, u.ru_nvcsw, u.ru_nivcsw);
    }
    fprintf(file, "],\"presents\":[");
    {
        std::lock_guard guard(shown);
        for (size_t i = 0; i < presents.size(); i++) fprintf(file, "%s%lld", i ? "," : "", presents[i]);
    }
    fprintf(file, "]}\n");
    fclose(file);
}

void mark() {
    static const long long first = setting("FRAME_METER_FIRST"), count = setting("FRAME_METER_COUNT"), stop = setting("FRAME_METER_STOP");
    static const bool toggles = setting("FRAME_METER_CALLGRIND") != 0;
    const long long index = frames++;
    if (!index) openCounters();
    if (stop && index == stop) raise(SIGSTOP);
    static const long long step = setting("FRAME_METER_STEP");
    if (step) {
        usleep(static_cast<useconds_t>(step * 1000));
        raise(SIGSTOP);
    }
    if (!count || index < first || index > first + count) return;
    if (index == first) {
        forgetPeak();
        before = threads();
        {
            std::lock_guard guard(exits);
            exited.clear();
        }
        marks.reserve(count + 1);
        usages.reserve(count + 1);
        std::lock_guard guard(shown);
        presents.clear();
        presents.reserve(count * 2);
        presented = 0;
    }
    rusage usage {};
    getrusage(RUSAGE_THREAD, &usage);
    usages.push_back(usage);
    marks.push_back({ now(CLOCK_MONOTONIC), now(mainClock()), now(CLOCK_PROCESS_CPUTIME_ID), presented });
    if (index == first + count) {
        presentedInside = presented;
        after = threads();
        {
            std::lock_guard guard(exits);
            for (auto &[id, thread] : exited) after.emplace(id, thread);
        }
        write();
    }
    if (toggles && (index == first || index == first + count)) {
        char command[96];
        snprintf(command, sizeof command, "callgrind_control -i %s %d >/dev/null 2>&1", index == first ? "on" : "off", getpid());
        if (system(command)) fprintf(stderr, "callgrind_control failed\n");
    }
    if (index == first + count && setting("FRAME_METER_EXIT")) _exit(0);
}

VKAPI_ATTR VkResult VKAPI_CALL queuePresent(VkQueue queue, const VkPresentInfoKHR *info) {
    PFN_vkQueuePresentKHR next;
    PFN_vkQueueWaitIdle waitIdle;
    {
        std::lock_guard guard(lock);
        next = devices[key(queue)].present;
        waitIdle = devices[key(queue)].waitIdle;
    }
    static const bool finishes = setting("FRAME_METER_FINISH") != 0;
    VkResult result = next(queue, info);
    if (finishes) waitIdle(queue);
    std::lock_guard guard(shown);
    if (presents.size() < presents.capacity()) presents.push_back(now(CLOCK_MONOTONIC));
    presented++;
    return result;
}

template <typename Info> Info *link(const void *chain, VkStructureType type) {
    auto *info = reinterpret_cast<Info *>(const_cast<void *>(chain));
    while (info && !(info->sType == type && info->function == VK_LAYER_LINK_INFO)) info = reinterpret_cast<Info *>(const_cast<void *>(info->pNext));
    return info;
}

VKAPI_ATTR VkResult VKAPI_CALL createInstance(const VkInstanceCreateInfo *info, const VkAllocationCallbacks *allocator, VkInstance *instance) {
    auto *chain = link<VkLayerInstanceCreateInfo>(info->pNext, VK_STRUCTURE_TYPE_LOADER_INSTANCE_CREATE_INFO);
    if (!chain) return VK_ERROR_INITIALIZATION_FAILED;
    auto next = chain->u.pLayerInfo->pfnNextGetInstanceProcAddr;
    chain->u.pLayerInfo = chain->u.pLayerInfo->pNext;
    VkResult result = reinterpret_cast<PFN_vkCreateInstance>(next(nullptr, "vkCreateInstance"))(info, allocator, instance);
    if (result == VK_SUCCESS) {
        std::lock_guard guard(lock);
        instances[key(*instance)] = next;
    }
    return result;
}

VKAPI_ATTR VkResult VKAPI_CALL createDevice(VkPhysicalDevice physical, const VkDeviceCreateInfo *info, const VkAllocationCallbacks *allocator, VkDevice *device) {
    auto *chain = link<VkLayerDeviceCreateInfo>(info->pNext, VK_STRUCTURE_TYPE_LOADER_DEVICE_CREATE_INFO);
    if (!chain) return VK_ERROR_INITIALIZATION_FAILED;
    auto instance = chain->u.pLayerInfo->pfnNextGetInstanceProcAddr;
    auto next = chain->u.pLayerInfo->pfnNextGetDeviceProcAddr;
    chain->u.pLayerInfo = chain->u.pLayerInfo->pNext;
    VkResult result = reinterpret_cast<PFN_vkCreateDevice>(instance(nullptr, "vkCreateDevice"))(physical, info, allocator, device);
    if (result == VK_SUCCESS) {
        std::lock_guard guard(lock);
        devices[key(*device)] = { next, reinterpret_cast<PFN_vkQueuePresentKHR>(next(*device, "vkQueuePresentKHR")), reinterpret_cast<PFN_vkQueueWaitIdle>(next(*device, "vkQueueWaitIdle")) };
    }
    return result;
}

}

EXPORT VKAPI_ATTR PFN_vkVoidFunction VKAPI_CALL FrameMeterDeviceProc(VkDevice device, const char *name) {
    if (!strcmp(name, "vkGetDeviceProcAddr")) return reinterpret_cast<PFN_vkVoidFunction>(FrameMeterDeviceProc);
    if (!strcmp(name, "vkQueuePresentKHR")) return reinterpret_cast<PFN_vkVoidFunction>(queuePresent);
    std::lock_guard guard(lock);
    auto found = devices.find(key(device));
    return found == devices.end() ? nullptr : found->second.next(device, name);
}

EXPORT VKAPI_ATTR PFN_vkVoidFunction VKAPI_CALL FrameMeterInstanceProc(VkInstance instance, const char *name) {
    if (!strcmp(name, "vkGetInstanceProcAddr")) return reinterpret_cast<PFN_vkVoidFunction>(FrameMeterInstanceProc);
    if (!strcmp(name, "vkGetDeviceProcAddr")) return reinterpret_cast<PFN_vkVoidFunction>(FrameMeterDeviceProc);
    if (!strcmp(name, "vkCreateInstance")) return reinterpret_cast<PFN_vkVoidFunction>(createInstance);
    if (!strcmp(name, "vkCreateDevice")) return reinterpret_cast<PFN_vkVoidFunction>(createDevice);
    if (!strcmp(name, "vkQueuePresentKHR")) return reinterpret_cast<PFN_vkVoidFunction>(queuePresent);
    if (!instance) return nullptr;
    std::lock_guard guard(lock);
    auto found = instances.find(key(instance));
    return found == instances.end() ? nullptr : found->second(instance, name);
}

EXPORT int pthread_create(pthread_t *thread, const pthread_attr_t *attributes, void *(*body)(void *), void *argument) {
    using Create = int (*)(pthread_t *, const pthread_attr_t *, void *(*)(void *), void *);
    static const auto next = reinterpret_cast<Create>(dlsym(RTLD_NEXT, "pthread_create"));
    return next(thread, attributes, begin, new Start { body, argument });
}

EXPORT void frame_meter_mark() { mark(); }

using FrameCallback = void (*)(float, float, float, double);
static FrameCallback hostFrame;

static void (*mainQueue())(void *)
{
    int file = open("/proc/self/exe", O_RDONLY);
    struct stat info {};
    if (file < 0 || fstat(file, &info)) return nullptr;
    auto *base = static_cast<const char *>(mmap(nullptr, info.st_size, PROT_READ, MAP_PRIVATE, file, 0));
    close(file);
    if (base == MAP_FAILED) return nullptr;
    auto *header = reinterpret_cast<const Elf64_Ehdr *>(base);
    auto *sections = reinterpret_cast<const Elf64_Shdr *>(base + header->e_shoff);
    const unsigned long slide = getauxval(AT_ENTRY) - header->e_entry;
    void (*found)(void *) = nullptr;
    for (int i = 0; i < header->e_shnum && !found; i++) {
        if (sections[i].sh_type != SHT_SYMTAB) continue;
        auto *symbols = reinterpret_cast<const Elf64_Sym *>(base + sections[i].sh_offset);
        auto *names = base + sections[sections[i].sh_link].sh_offset;
        for (size_t at = 0; at < sections[i].sh_size / sizeof(Elf64_Sym) && !found; at++) {
            if (!strcmp(names + symbols[at].st_name, "_dispatch_main_queue_callback_4CF")) found = reinterpret_cast<void (*)(void *)>(slide + symbols[at].st_value);
        }
    }
    munmap(const_cast<char *>(base), info.st_size);
    return found;
}

static double (*hostTick)();
static bool ticked;

static void beginFrame()
{
    static void (*const drain)(void *) = setting("FRAME_METER_MAIN_QUEUE") ? mainQueue() : nullptr;
    mark();
    if (drain) drain(nullptr);
}

static double markedTick()
{
    beginFrame();
    ticked = true;
    return hostTick();
}

static void markedFrame(float width, float height, float scale, double time)
{
    if (!ticked) beginFrame();
    ticked = false;
    hostFrame(width, height, scale, time);
}

EXPORT void loom_host_on_tick(double (*tick)())
{
    hostTick = tick;
    reinterpret_cast<void (*)(double (*)())>(dlsym(RTLD_NEXT, "loom_host_on_tick"))(markedTick);
}

EXPORT bool loom_host_run(const char *title, float width, float height, FrameCallback frame, void *mouse, void *scroll, void *key)
{
    using Run = bool (*)(const char *, float, float, FrameCallback, void *, void *, void *);
    hostFrame = frame;
    return reinterpret_cast<Run>(dlsym(RTLD_NEXT, "loom_host_run"))(title, width, height, markedFrame, mouse, scroll, key);
}
