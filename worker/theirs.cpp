#include <algorithm>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <ctime>
#include <vector>
constexpr int original = 512;
__attribute__((noinline)) std::vector<uint8_t> scaled(const uint8_t *source, int side)
{
    struct Place {
        int low, high, share;
    };
    std::vector<Place> places(side);
    const double step = double(original) / side;
    for (int i = 0; i < side; i++) {
        const double at = std::clamp((i + 0.5) * step - 0.5, 0.0, double(original - 1));
        const int low = int(at);
        places[i] = { low, std::min(original - 1, low + 1), int((at - low) * 256) };
    }
    std::vector<uint8_t> made(size_t(side) * side * 4);
    for (int y = 0; y < side; y++) {
        const auto row = places[y];
        const uint8_t *top = source + size_t(row.low) * original * 4, *bottom = source + size_t(row.high) * original * 4;
        uint8_t *line = made.data() + size_t(y) * side * 4;
        for (int x = 0; x < side; x++) {
            const auto column = places[x];
            for (int channel = 0; channel < 4; channel++) {
                const auto value = [&](const uint8_t *from) { return from[column.low * 4 + channel] * (256 - column.share) + from[column.high * 4 + channel] * column.share; };
                line[x * 4 + channel] = uint8_t((value(top) * (256 - row.share) + value(bottom) * row.share) >> 16);
            }
        }
    }
    return made;
}

int main(int, char **a) {
    std::vector<uint8_t> film(48u * 512 * 512 * 4); for (size_t i = 0; i < film.size(); i++) film[i] = uint8_t(i * 7 + i / (512 * 512 * 4));
    int side = atoi(a[1]), times = atoi(a[2]), sum = 0; auto began = clock();
    for (int n = 0; n < times; n++) sum += scaled(film.data() + size_t(n % 48) * 512 * 512 * 4, side)[side * 5];
    printf("theirs %d %d %d %f ms each\n", side, times, sum, double(clock() - began) / 1000 / times);
}
