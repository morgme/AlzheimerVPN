#include "../../client/core/controllers/apiTrafficPolicy.h"
#include <cassert>
#include <cstdio>
#include <thread>
#include <atomic>
#include <vector>

int main()
{
    using namespace ApiTraffic;
    const auto epoch = QDateTime::fromString("2026-12-31T12:00:00Z", Qt::ISODate);
    assert(retryMs({}) == 60000);
    assert(retryMs({{"retry_after", 90}}) == 90000);
    assert(retryMs({{"retry_after", -1}}) == 60000);
    assert(retryMs({{"Retry-After", "invalid"}}) == 60000);
    assert(retryMs({{"headers", QJsonObject{{"Retry-After", "Thu, 31 Dec 2026 12:02:00 GMT"}}}}, epoch) == 120000);
    assert(retryMs({{"headers", QJsonObject{{"retry-after", "12"}}}}) == 12000);

    Budget budget;
    for (int i = 0; i < 20; ++i) assert(budget.acquire("a", i * 2000));
    assert(!budget.acquire("a", 59999));
    assert(budget.acquire("a", 60000));
    budget.pause("a", 90000, 60000);
    budget.pause("a", 1000, 61000);
    assert(!budget.acquire("a", 149999));
    assert(budget.acquire("b", 62000));
    assert(budget.acquire("a", 150000));
    std::atomic<int> accepted{0};
    std::vector<std::thread> threads;
    for (int i = 0; i < 24; ++i)
        threads.emplace_back([&] { if (budget.acquire("c", 0)) ++accepted; });
    for (auto &thread : threads) thread.join();
    assert(accepted == 6);
    assert(!budget.acquire("c", 9999));
    assert(budget.acquire("c", 10000));

    AccountCache cache;
    QJsonObject profile{{"id", 1}}, data{{"countries", "example"}}, out;
    assert(!cache.lookup("a", profile, out, 0));
    cache.store("a", profile, data, 0);
    assert(!cache.lookup("b", profile, out, 5));
    assert(!cache.lookup("a", {{"id", 2}}, out, 5));
    int hits = 0;
    for (int i = 1; i < 10; ++i)
        if (cache.lookup("a", profile, out, i * 5000)) ++hits;
    assert(hits == 9 && out == data);
    assert(cache.lookup("a", profile, out, 59999));
    assert(!cache.lookup("a", profile, out, 60000));
    cache = {};
    assert(!cache.lookup("a", profile, out, 1));
    std::puts("OK: retry, rolling limits, concurrency, cache isolation, expiry. 10 reads: 1 miss, 9 hits.");
}
