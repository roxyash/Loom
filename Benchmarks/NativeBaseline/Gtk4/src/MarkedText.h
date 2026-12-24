#pragma once
#include "Drawing.h"

struct Mark {
    int start = 0, end = 0;
};

void addMarkedText(Nodes &nodes, PangoLayout *layout, const Mark &mark, const GdkRGBA &color, float x, float y);
