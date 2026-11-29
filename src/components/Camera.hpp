#pragma once
#include <glm/glm.hpp>
#include "Component.hpp"

class Camera : public Component {
    public:
        static constexpr ComponentType TYPE = ComponentType::Camera;
        float fov;
        float near_plane;
        float far_plane;
        Camera(GameObject* owner_,
               float fov_ = 80.0f,
               float near_plane_ = 0.1f,
               float far_plane_ = 10.0f);
};
