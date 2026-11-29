#include "Camera.hpp"

Camera::Camera(GameObject* owner_,
               float fov_,
               float near_plane_,
               float far_plane_)
    : Component(owner_)
{
    fov = fov_;
    near_plane = near_plane_;
    far_plane = far_plane_;
};
