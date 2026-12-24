#include "Pictures.h"
#include <algorithm>
#include <pthread.h>

struct Pictures::Request {
    std::weak_ptr<Pictures *> pictures;
    bool isLast = false;
    int number = 0, side = 0;
    GdkTexture *texture = nullptr;
};

Pictures::Pictures(const std::string &folder, std::function<void()> arrived) : arrived(std::move(arrived)), requests(g_async_queue_new())
{
    for (int number = 0; number < photos; number++) {
        GError *error = nullptr;
        originals.emplace_back(g_mapped_file_new((folder + "/photo-" + std::to_string(number) + ".rgba").c_str(), FALSE, &error));
        if (error) g_error("%s", error->message);
    }
    worker = std::thread(&Pictures::work, this);
    pthread_setname_np(worker.native_handle(), "photos");
}

Pictures::~Pictures()
{
    auto *last = new Request;
    last->isLast = true;
    g_async_queue_push(requests, last);
    worker.join();
    g_async_queue_unref(requests);
}

SharedTexture Pictures::photo(int number, int side)
{
    const auto [place, isNew] = kept.try_emplace({ number, side });
    if (isNew) g_async_queue_push(requests, new Request { self, false, number, side });
    place->second.used = ++turn;
    return place->second.texture;
}

void Pictures::trim()
{
    while (keptBytes > limit) {
        auto oldest = kept.end();
        for (auto place = kept.begin(); place != kept.end(); ++place)
            if (place->second.texture && (oldest == kept.end() || place->second.used < oldest->second.used)) oldest = place;
        keptBytes -= size_t(oldest->first.second) * oldest->first.second * 4;
        kept.erase(oldest);
    }
}

void Pictures::work()
{
    while (true) {
        auto *request = static_cast<Request *>(g_async_queue_pop(requests));
        if (request->isLast) {
            delete request;
            return;
        }
        auto *pixels = new std::vector<uint8_t>(scaled(request->number, request->side));
        GBytes *bytes = g_bytes_new_with_free_func(pixels->data(), pixels->size(), [](gpointer data) { delete static_cast<std::vector<uint8_t> *>(data); }, pixels);
        request->texture = gdk_memory_texture_new(request->side, request->side, GDK_MEMORY_R8G8B8A8_PREMULTIPLIED, bytes, gsize(request->side) * 4);
        g_bytes_unref(bytes);
        g_main_context_invoke_full(nullptr, G_PRIORITY_DEFAULT, deliver, request, nullptr);
    }
}

gboolean Pictures::deliver(gpointer data)
{
    const std::unique_ptr<Request> request(static_cast<Request *>(data));
    SharedTexture texture(request->texture, Unref());
    const auto held = request->pictures.lock();
    if (!held) return G_SOURCE_REMOVE;
    auto &pictures = **held;
    pictures.kept[{ request->number, request->side }].texture = std::move(texture);
    pictures.keptBytes += size_t(request->side) * request->side * 4;
    pictures.trim();
    pictures.arrived();
    return G_SOURCE_REMOVE;
}

std::vector<uint8_t> Pictures::scaled(int number, int side) const
{
    const auto *source = reinterpret_cast<const uint8_t *>(g_mapped_file_get_contents(originals[number % photos].get()));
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
