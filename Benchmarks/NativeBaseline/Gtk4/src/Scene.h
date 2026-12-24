#pragma once
#include "Drawing.h"
#include "Pictures.h"
#include "Script.h"
#include <memory>

class Scene {
public:
    struct Setting {
        Records &records;
        Pictures &pictures;
        PangoContext *text;
        double width, height;
    };

    virtual ~Scene() = default;
    virtual void apply(const Step &step) = 0;
    virtual void scroll(double distance) = 0;
    virtual bool advance(double now) = 0;
    virtual void pictureArrived() = 0;
    virtual NodeHandle draw() = 0;

    static std::unique_ptr<Scene> open(const std::string &name, const Setting &setting);
};
