#pragma once
#include "Component.hpp"
#include "../MeshRegion.hpp"

class Render : public Component {
    public:
        static constexpr ComponentType TYPE = ComponentType::Render;
        bool visible;
        uint8_t region;
        uint32_t texture;
        // Texture reference
        Render(GameObject* owner_,
               bool visible_ = true,
               uint8_t region_ = 0,
               uint32_t texture_ = 0);
};
