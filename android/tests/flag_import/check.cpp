#include "../../client/ui/controllers/flagLimits.h"
#include "../../client/ui/controllers/sessionPolicy.h"
#include <cstdio>
#include <algorithm>

using SessionPolicy::Action;
static_assert(SessionPolicy::decide(true, 0, 0, 10) == Action::kBEGIN_SESSION);
static_assert(SessionPolicy::decide(true, 10, 20, 30) == Action::kACCUMULATE);
static_assert(SessionPolicy::decide(false, 10, 20, 30) == Action::kFINALIZE);
static_assert(SessionPolicy::decide(false, 0, 0, 10) == Action::kIGNORE);
static_assert(SessionPolicy::decide(true, 10, 20, 15) == Action::kIGNORE);
static_assert(LatencyPolicy::intervalMs(-2) == 15000);
static_assert(LatencyPolicy::intervalMs(1) == 60000);

int main(int argc, char **argv)
{
    for (int a = 1; a <= 5; ++a)
        for (int b = 1; b <= 5; ++b)
            for (int c = 1; c <= 5; ++c) {
                int samples[] = {a, b, c};
                std::sort(samples, samples + 3);
                if (LatencyPolicy::median(a, b, c) != samples[1]) return 2;
            }
    if (argc != 2) return 1;
    auto file = std::fopen(argv[1], "r");
    if (!file) return 1;
    int n, w, h;
    while (std::fscanf(file, "%d%d%d", &n, &w, &h) == 3)
        std::puts(FlagLimits::accepts(n, w, h) ? "1" : "0");
    return std::feof(file) ? 0 : 1;
}
