#include "Render.hpp"

Render::Render(GameObject* owner_,
               bool visible_,
               uint8_t region_,
               uint32_t texture_)
    : Component(owner_)
{
    visible = visible_;
    region = region_;
    texture = texture_;
};
