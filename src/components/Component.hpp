#pragma once

class GameObject;

#include <concepts>
enum class ComponentType {
    Transform, 
    Render,
    Camera,
    Physics,
    Collider,
    COUNT
};

class Component{
    public:
        GameObject* owner = nullptr;
        Component(GameObject* owner_);
        virtual ~Component() = default;
};

template <typename T>
concept ComponentLike = std::derived_from<T, Component>;

