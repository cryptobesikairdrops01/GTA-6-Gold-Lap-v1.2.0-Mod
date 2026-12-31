#pragma once
#include <atomic>
#include <cstdint>

namespace goldlap {
// A caller sees either the whole previous rule or the whole new rule.
// Only the ViceHook script fiber changes it. Game workers just read it.
struct Clock {
    static constexpr uint32_t limit = 15 * 60 * 1000;
    static constexpr uint64_t stopped = uint64_t{1} << 63;
    static_assert(std::atomic<uint64_t>::is_always_lock_free);
    std::atomic<uint64_t> rule{0};

    // Low 32 bits: time omitted on earlier pauses. Next 31: pause start.
    // Elapsed time is modulo 2^31 ms. Even if the controlling script stops
    // ticking, the game sees time advance again after the safety limit.
    static uint32_t read(uint64_t r, uint32_t now) {
        uint32_t result = now - static_cast<uint32_t>(r);
        if (!(r & stopped)) return result;
        const uint32_t elapsed = (now - static_cast<uint32_t>(r >> 32)) & 0x7fffffffU;
        if (elapsed >= 0x40000000U) return result; // earlier sample or a clock reset
        return result - (elapsed < limit ? elapsed : limit);
    }

    void pause(uint32_t now) {
        const uint64_t old = rule.load();
        if (!(old & stopped)) rule.store(stopped | (uint64_t{now} << 32) | old);
    }
    void renew(uint32_t now) {
        const uint32_t omitted = now - read(rule.load(),now);
        rule.store(stopped | (uint64_t{now} << 32) | omitted);
    }
    void resume(uint32_t now) {
        rule.store(now - read(rule.load(), now));
    }
};
}
