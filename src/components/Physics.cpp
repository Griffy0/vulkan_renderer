#include "Physics.hpp"
#include "../GameObject.hpp"
#include <stdexcept>

Physics::Physics(GameObject* owner_, 
                 float mass_,
                 float gravityMultiplier_,
                 glm::vec3 drag_coefficients_,
                 glm::vec3 velocity_,
                 glm::vec3 acceleration_)
    : Component(owner_)
{
    transform = owner_->getComponent<Transform>();
    if (!transform) {
        throw std::runtime_error("No Transform component found!");
    };
    
    mass = mass_;
    gravityMultiplier = gravityMultiplier_;
    drag_coefficients = drag_coefficients_;
    velocity = velocity_;
    acceleration = acceleration_;
};

void Physics::addForce(glm::vec3 force) {
    velocity += force / mass;
};
