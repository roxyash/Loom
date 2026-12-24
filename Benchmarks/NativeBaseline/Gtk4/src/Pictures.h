#pragma once
#include "Handles.h"
#include <cstdint>
#include <functional>
#include <map>
#include <memory>
#include <string>
#include <thread>
#include <vector>

class Pictures {
public:
    Pictures(const std::string &folder, std::function<void()> arrived);
    ~Pictures();

    SharedTexture photo(int number, int side);

private:
    struct Request;
    struct MappedUnref {
        void operator()(GMappedFile *file) const { g_mapped_file_unref(file); }
    };

    void work();
    std::vector<uint8_t> scaled(int number, int side) const;
    static gboolean deliver(gpointer data);

    void trim();

    static constexpr int photos = 48, original = 512;
    static constexpr size_t limit = 64 << 20;

    std::shared_ptr<Pictures *> self = std::make_shared<Pictures *>(this);
    std::function<void()> arrived;
    std::vector<std::unique_ptr<GMappedFile, MappedUnref>> originals;
    struct Photo {
        SharedTexture texture;
        uint64_t used = 0;
    };

    std::map<std::pair<int, int>, Photo> kept;
    size_t keptBytes = 0;
    uint64_t turn = 0;
    GAsyncQueue *requests;
    std::thread worker;
};
