// Offline story mode, ViceHook 0.38.1 and GTA VI 1.0.2.1.
// See README for the build-specific timer ABI reference and limitations.
#define WIN32_LEAN_AND_MEAN
#define NOMINMAX
#include <main.h>
#include <intrin.h>
#include <cstring>
#include "clock.h"

namespace {
using goldlap::Clock;
using Handler = void (*)(void*);
HMODULE self;
uintptr_t base;
size_t imageSize;
constexpr uint32_t build = 1794606036;
constexpr size_t signatureSize = 34;
constexpr uint64_t nativeIds[] = {0x582C0998B0981713ULL, 0xDEFC528DB7C473ABULL};
constexpr uintptr_t positions[] = {0x03E85810, 0x03E857D0};
constexpr uint64_t signatures[] = {0x1e14513950fefe89ULL, 0xd8f02973b352bc33ULL};
Clock clocks[2];
void* original[2]{};
int handles[2]{};
bool paused = false;
bool heartbeat = false;
uint32_t started;

// Game workers may enter concurrently. Keep the game handler's normal
// behavior and adjust only its single integer answer for game callers.
struct Call {
    void* args;
    int64_t* result;
    int32_t argc;
};
static_assert(sizeof(void*) == 8 && offsetof(Call, result) == 8 && offsetof(Call, argc) == 16);
template<int I> __declspec(noinline) void sample(void* context) {
    const uintptr_t caller = reinterpret_cast<uintptr_t>(_ReturnAddress());
    const auto rule = clocks[I].rule.load();
    reinterpret_cast<Handler>(original[I])(context);
    if (!rule || caller - base >= imageSize || !context) return;
    auto& call = *static_cast<Call*>(context);
    if (call.argc < 0 || !call.result) return;
    const uint32_t input = static_cast<uint32_t>(*call.result);
    *call.result = static_cast<int32_t>(Clock::read(rule, input));
}

bool attach() {
    if (handles[0] && handles[1]) return true;
    if (handles[0] || handles[1] || getGameVersion() != build) return false;
    base = reinterpret_cast<uintptr_t>(getGameImage(&imageSize));
    if (!base || imageSize != 0x0B06D000) return false;
    uint8_t bytes[2][signatureSize];
    for (int i=0; i<2; ++i) {
        if (!nativeExists(nativeIds[i]) ||
            !memRead(reinterpret_cast<void*>(base+positions[i]), bytes[i], signatureSize)) return false;
        uint64_t checksum = 14695981039346656037ULL;
        for (auto byte : bytes[i]) checksum = (checksum ^ byte) * 1099511628211ULL;
        if (checksum != signatures[i]) return false;
    }
    const Handler callbacks[] = {sample<0>, sample<1>};
    for (int i=0; i<2; ++i) {
        handles[i] = hookInstall(self, reinterpret_cast<void*>(base+positions[i]),
                                 reinterpret_cast<void*>(callbacks[i]), &original[i],
                                 bytes[i], static_cast<int>(signatureSize));
        if (handles[i] <= 0) {
            handles[i] = 0;
            if (i == 1 && hookRemove(handles[0])) handles[0] = 0;
            return false;
        }
    }
    return true;
}

bool timeNow(uint32_t (&now)[2]) {
    for (int i=0; i<2; ++i) {
        nativeInit(nativeIds[i]);
        const auto cells = nativeCall();
        if (!cells) return false;
        now[i] = static_cast<uint32_t>(cells[0]);
    }
    return true;
}

enum class Request { none, toggle, resume, safety };
Request request = Request::none;
void receive(const char* name, const char*, void*) {
    // The host dispatches events on the script thread before the next tick.
    if (std::strcmp(name, "goldlap.timer.toggle") == 0) {
        if (request == Request::none) request = Request::toggle;
    } else if (std::strcmp(name, "goldlap.timer.resume") == 0) {
        request = Request::resume;
    } else if (std::strcmp(name, "goldlap.timer.alive") == 0) {
        heartbeat = paused;
    } else if (paused || request == Request::toggle) {
        request = Request::safety;
    }
}

void report(const char* value) {
    if (!eventEmit("goldlap.timer.state", value)) logLine("Gold Lap: timer notification queue full");
}

void update() {
    const Request op = request;
    request = Request::none;
    const bool renew = heartbeat;
    heartbeat = false;
    if (!paused && op == Request::none) return;
    if (!paused && op != Request::toggle) {
        report("\"running\"");
        return;
    }
    const auto state = gameState(nullptr);
    if (!paused && (state != 0 || !attach())) {
        logLine("Gold Lap: timer unavailable. Check game state, 1.0.2.1 build and conflicting timer mods.");
        report("\"unavailable\"");
        return;
    }
    uint32_t now[2]{};
    if (!timeNow(now)) {
        if (paused) request = Request::safety; // retry until the clocks can be read
        else report("\"unavailable\"");
        return;
    }
    if (!paused) {
        for (int i=0; i<2; ++i) clocks[i].pause(now[i]);
        paused = true;
        started = now[1];
        logLine("Gold Lap: script timers paused");
        report("\"paused\"");
        return;
    }
    const bool stop = (state & (VH_STATE_DEAD | VH_STATE_LOADING | VH_STATE_SWITCHING)) != 0
                   || now[1] - started >= Clock::limit;
    if (op == Request::none && !stop) {
        // A live controller can keep a long trial paused. A lost Lua host
        // cannot leave story scripts waiting indefinitely.
        if (renew) {
            for (int i=0; i<2; ++i) clocks[i].renew(now[i]);
            started = now[1];
        }
        return;
    }
    for (int i=0; i<2; ++i) clocks[i].resume(now[i]);
    paused = false;
    logLine("Gold Lap: script timers resumed");
    report(stop || op == Request::safety ? "\"auto\"" : "\"running\"");
    // Keep the offset until this session ends. Removing it here would
    // immediately charge a still-running challenge for the whole pause.
}

void run() {
    const char* names[] = {"mission_ended","player_died","mods_reloading","goldlap.timer.alive",
                           "goldlap.timer.resume","goldlap.timer.toggle"};
    for (const char* name : names) {
        if (!eventSubscribe(self, name, receive, nullptr)) {
            logLine("Gold Lap: timer subscription failed");
            return;
        }
    }
    logLine("GoldLapTimer 1.3.0 ready. Waiting for the first pause request.");
    for (;;) {
        update();
        scriptWait(0);
    }
}
}

BOOL WINAPI DllMain(HMODULE module, DWORD reason, LPVOID) {
    if (reason == DLL_PROCESS_ATTACH) {
        self = module;
        scriptRegister(module, run);
    } else if (reason == DLL_PROCESS_DETACH) {
        scriptUnregister(module);
    }
    return TRUE;
}
