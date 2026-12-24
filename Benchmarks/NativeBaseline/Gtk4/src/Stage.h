#pragma once
#include "Scene.h"

struct StageOptions {
    std::string scene, folder;
    int frames = 240, settle = 620;
};

GtkWidget *stageNew(StageOptions options);
void stageSize(GtkWidget *stage, int *width, int *height);
