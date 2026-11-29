#pragma once
#include <glm/glm.hpp>
#include <glm/gtc/quaternion.hpp>

#include <vector>
#include "Component.hpp"

class Transform : public Component {
    public: 
        static constexpr ComponentType TYPE = ComponentType::Transform;
        Transform* parent = nullptr;
        std::vector<Transform*> children;
        glm::vec3 pos = {0.0f, 0.0f, 0.0f}; // Object world pos
        glm::vec3 scale = {1.0f, 1.0f, 1.0f}; // Object scale
        glm::vec3 center = {0.0f, 0.0f, 0.0f}; // Rotation center
        glm::quat rot = {1.0f, 0.0f, 0.0f, 0.0f}; // Rotation quaternion
        Transform(GameObject* owner_,
                  glm::vec3 pos_ = glm::vec3(0.0f),
                  glm::vec3 scale_ = glm::vec3(1.0f),
                  glm::quat rot_ = glm::quat(1, 0, 0, 0),
                  glm::vec3 center_ = glm::vec3(0.0f));

    glm::mat4 toWorld();
    void rotate(glm::vec3 v);
};
