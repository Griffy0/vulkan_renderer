#pragma once

enum class ColliderType {
    Cube,
    Sphere,
    Mesh
};

class Collider {
    public:
        ColliderType type;
        bool axis_aligned;


};
