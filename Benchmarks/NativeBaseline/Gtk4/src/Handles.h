#pragma once
#include <gtk/gtk.h>
#include <memory>

struct Unref {
    void operator()(gpointer object) const { g_object_unref(object); }
    void operator()(GskRenderNode *node) const { gsk_render_node_unref(node); }
};

using TextureHandle = std::unique_ptr<GdkTexture, Unref>;
using NodeHandle = std::unique_ptr<GskRenderNode, Unref>;
using LayoutHandle = std::unique_ptr<PangoLayout, Unref>;
using SharedTexture = std::shared_ptr<GdkTexture>;
