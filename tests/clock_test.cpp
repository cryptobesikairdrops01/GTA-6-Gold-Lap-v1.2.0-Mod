#include "../native/clock.h"
#include <cassert>
#include <cstdio>
#include <thread>
#include <vector>

int main() {
    using goldlap::Clock;
    for (uint32_t start : {0U,1U,93000U,0x7ffffff0U,0xfffffff0U}) {
        Clock clock;
        auto read = [&](uint32_t time){ return Clock::read(clock.rule.load(), time); };
        assert(read(start)==start);
        clock.pause(start);
        assert(read(start+60000)==start);
        clock.pause(start+60000);
        assert(read(start+61000)==start);
        clock.resume(start+61000);
        assert(read(start+61000)==start);
        assert(read(start+61500)==start+500);
        clock.pause(start+62000);
        assert(read(start+76000)==start+1000);
        clock.resume(start+86000);
        assert(read(start+88000)==start+3000);
        clock.pause(start+89000);
        assert(read(start+89000+Clock::limit)==start+4000);
        assert(read(start+89000+Clock::limit+55)==start+4055);
        clock.resume(start+89000+Clock::limit+55);
        assert(read(start+89000+Clock::limit+65)==start+4065);
    }
    Clock c;
    std::vector<std::thread> players;
    for (int i=0; i<4; ++i) players.emplace_back([&c]{
        for (int j=0; j<200000; ++j) {
            const auto time = Clock::read(c.rule.load(), 1400);
            assert(time==1000 || time==1400);
        }
    });
    for (int j=0; j<10000; ++j) { c.pause(1000); c.resume(1000); }
    for (auto& t : players) t.join();
    puts("PASS: pause, repeat, resume, timeout, rollover and concurrent clock readers");
}
