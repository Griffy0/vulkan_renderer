#pragma once
#include <glm/glm.hpp>
#include "Component.hpp"
#include "Transform.hpp"

class Physics : public Component {
    public:
        static constexpr ComponentType TYPE = ComponentType::Physics;
        Transform* transform;
        float mass;
        float gravityMultiplier;
        glm::vec3 drag_coefficients;
        glm::vec3 velocity;
        glm::vec3 acceleration;
        Physics(GameObject* owner_,
                float mass_ = 1.0f,
                float gravityMultiplier_ = 1.0f,
                glm::vec3 drag_coefficients_ = glm::vec3(1.0f),
                glm::vec3 velocity_ = glm::vec3(0.0f),
                glm::vec3 acceleration_ = glm::vec3(0.0f));

        void addForce(glm::vec3 force);
};
