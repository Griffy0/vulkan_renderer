#pragma once
#include <glm/glm.hpp>
#include <glm/gtx/quaternion.hpp>
#include <vector>
#include "Component.hpp"
#include "Transform.hpp"
#include "../GameObject.hpp"

struct Interval {
    float min;
    float max;
};

struct Manifold {
    bool colliding = false;
    glm::vec3 normal = glm::vec3(0,0,1);
    float depth = FLT_MAX;
    std::vector<glm::vec3> contacts = {};
};

struct Line {
    glm::vec3 start;
    glm::vec3 end;
};

class Collider : public Component {
    public: 
        static constexpr ComponentType TYPE = ComponentType::Collider;
        Transform* transform;
        glm::vec3 offset;
        Collider(GameObject* owner_, glm::vec3 offset_ = {0,0,0});
        glm::vec3 getWorldPos();
        //virtual glm::vec3 getMin() = 0;
        //virtual glm::vec3 getMax() = 0;
        virtual Interval getInterval(const glm::vec3& axis) = 0;
};

class AABB : public Collider {
    public:
        glm::vec3 extents;
        AABB(GameObject* owner_, 
             glm::vec3 offset_ = glm::vec3(0), 
             glm::vec3 extents_ = glm::vec3(0.5f));
        glm::vec3 getMin();
        glm::vec3 getMax();
        std::vector<glm::vec3> getVertices();
        Interval getInterval(const glm::vec3& axis) override;
};

class OBB : public Collider {
    public:
        glm::vec3 extents;
        glm::quat rot;
        glm::quat* parentRot = nullptr;
        OBB(GameObject* owner_, 
            glm::vec3 offset_ = glm::vec3(0), 
            glm::vec3 extents_ = glm::vec3(0.5f), 
            glm::mat3 rot_ = glm::mat3());
        //glm::vec3 getMin() override;
        //glm::vec3 getMax() override;
        glm::mat3 getWorldRot() const;
        std::vector<glm::vec3> getVertices();
        Interval getInterval(const glm::vec3& axis) override;
};

struct Collision {
    GameObject& a;
    GameObject& b;
};


//bool CollisionCheck(Collider* a, Collider* b);
std::vector<glm::vec3> getAxes(glm::mat3 A, glm::mat3 B);

bool CollisionCheck(AABB& a, AABB& b);
bool CollisionCheck(AABB& aabb, OBB& obb);
bool CollisionCheck(OBB& obb, AABB& aabb);
bool CollisionCheck(OBB& obb, OBB& obb2);

Manifold FindCollisionFeatures(OBB& A, OBB& B);
