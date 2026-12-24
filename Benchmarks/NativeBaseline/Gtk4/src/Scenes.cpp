#include "MediaGrid.h"
#include "SearchList.h"
#include "ZoomGrid.h"

std::unique_ptr<Scene> Scene::open(const std::string &name, const Setting &setting)
{
    if (name == "media-grid-zoom") return std::make_unique<ZoomGrid>(setting);
    if (name == "media-grid-fling") return std::make_unique<MediaGrid>(setting);
    if (name == "search-typing") return std::make_unique<SearchList>(setting);
    g_error("no scene named %s", name.c_str());
}
