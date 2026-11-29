#include <glm/gtx/quaternion.hpp>
#include <glm/glm.hpp>
#include <vector>
#include "Collider.hpp"
#include "Transform.hpp"

Interval getPolygonInterval(std::vector<glm::vec3> vertices, const glm::vec3& axis) {
    Interval result;
    result.min = result.max = glm::dot(axis, vertices[0]);
    for (glm::vec3 vertex : vertices) {
        float projection = glm::dot(axis, vertex);
        result.min = glm::min(result.min, projection);
        result.max = glm::max(result.max, projection);
    };
    return result;
};

Collider::Collider(GameObject* owner_, glm::vec3 offset_)
    : Component(owner_) {
    transform = owner_->getComponent<Transform>();
    offset = offset_;
};

glm::vec3 Collider::getWorldPos() {
    return offset + transform->pos;
};

AABB::AABB(GameObject* owner_, glm::vec3 offset_, glm::vec3 extents_) : Collider(owner_, offset_) {
    extents = extents_;
};

glm::vec3 AABB::getMin() {
    glm::vec3 pos = getWorldPos(); 
    return glm::vec3(
            pos.x - extents.x, 
            pos.y - extents.y, 
            pos.z - extents.z);
};

glm::vec3 AABB::getMax() {
    glm::vec3 pos = getWorldPos(); 
    return glm::vec3(
            pos.x + extents.x, 
            pos.y + extents.y, 
            pos.z + extents.z);
};

std::vector<glm::vec3> AABB::getVertices() {
    glm::vec3 min = getMin();
    glm::vec3 max = getMax();
    std::vector<glm::vec3> vertices = {
        glm::vec3(min.x, max.y, max.z),
        glm::vec3(min.x, max.y, min.z),
        glm::vec3(min.x, min.y, max.z),
        glm::vec3(min.x, min.y, min.z),
        glm::vec3(max.x, max.y, max.z),
        glm::vec3(max.x, max.y, min.z),
        glm::vec3(max.x, min.y, max.z),
        glm::vec3(max.x, min.y, min.z)
    };
    return vertices;
};

Interval AABB::getInterval(const glm::vec3& axis) {
        return getPolygonInterval(getVertices(), axis);
};

OBB::OBB(GameObject* owner_, glm::vec3 offset_, glm::vec3 extents_, glm::mat3 rot_) : Collider(owner_, offset_) {
    extents = extents_;
    rot = glm::toQuat(rot_);
    parentRot = &owner_->getComponent<Transform>()->rot;
};

glm::mat3 OBB::getWorldRot() const {
    return glm::toMat3(*parentRot * rot);
};

std::vector<glm::vec3> OBB::getVertices() {
    glm::vec3 C = getWorldPos();
    glm::mat3 O = getWorldRot();
    const glm::vec3 E = extents;
    glm::vec3 X = O[0] * E[0];
    glm::vec3 Y = O[1] * E[1];
    glm::vec3 Z = O[2] * E[2];
    std::vector<glm::vec3> vertices = {
        C + X + Y + Z,
        C + X + Y - Z,
        C + X - Y + Z,
        C + X - Y - Z,
        C - X + Y + Z,
        C - X + Y - Z,
        C - X - Y + Z,
        C - X - Y - Z
    };
    return vertices;
};

Interval OBB::getInterval(const glm::vec3& axis) {
    return getPolygonInterval(getVertices(), axis);
};

std::vector<glm::vec3> getAxes(glm::mat3 A, glm::mat3 B) {
    std::vector<glm::vec3> result = {
        A[0],
        A[1],
        A[2],
        B[0],
        B[1],
        B[2],
        glm::cross(A[0], B[0]),
        glm::cross(A[0], B[1]),
        glm::cross(A[0], B[2]),

        glm::cross(A[1], B[0]),
        glm::cross(A[1], B[1]),
        glm::cross(A[1], B[2]),

        glm::cross(A[2], B[0]),
        glm::cross(A[2], B[1]),
        glm::cross(A[2], B[2])
    };
    return result;
};

bool CollisionCheck(AABB& a, AABB& b) {
    glm::vec3 aMin = a.getMin();
    glm::vec3 aMax = a.getMax();
    glm::vec3 bMin = b.getMin();
    glm::vec3 bMax = b.getMax();
    return ((aMin.x <= bMax.x && aMax.x >= bMin.x)
         && (aMin.y <= bMax.y && aMax.y >= bMin.y)
         && (aMin.z <= bMax.z && aMax.z >= bMin.z));
    /*
    glm::vec3 clipDepth = {
        std::min(aMax.x, bMax.x) - std::max(aMin.x, bMin.x),
        std::min(aMax.y, bMax.y) - std::max(aMin.y, bMin.y),
        std::min(aMax.z, bMax.z) - std::max(aMin.z, bMin.z)
    };
    bool isClipping = (
               clipDepth.x >= 0
            && clipDepth.y >= 0
            && clipDepth.z >= 0);
    return Intersection{isClipping, clipDepth};*/
};

bool CollisionCheck(AABB& aabb, OBB& obb) {
    auto overlapOnAxis = [](AABB& aabb, OBB& obb, const glm::vec3& axis) {
        Interval a = aabb.getInterval(axis);
        Interval b = obb.getInterval(axis);
        return ((b.min <= a.max) && (a.min <= b.max));
    };

    glm::mat3 O = obb.getWorldRot();

    std::vector<glm::vec3> axes = getAxes(glm::mat3(
                                              1, 0, 0,
                                              0, 1, 0,
                                              0, 0, 1),
                                          O);

    for (glm::vec3 axis : axes){
        if (!overlapOnAxis(aabb, obb, axis)){
            return false;
        };
    };
    return true;
};

bool CollisionCheck(OBB& obb, OBB& obb2) {
    auto overlapOnAxis = [](OBB& obb, OBB& obb2, const glm::vec3& axis) {
        Interval a = obb.getInterval(axis);
        Interval b = obb2.getInterval(axis);
        return ((b.min <= a.max) && (a.min <= b.max));
    };

    glm::mat3 O = obb.getWorldRot();
    glm::mat3 O2 = obb.getWorldRot();

    std::vector<glm::vec3> axes = getAxes(O, O2);

    for (glm::vec3 axis : axes){
        if (!overlapOnAxis(obb, obb2, axis)){
            return false;
        };
    };
    return true;
};


bool CollisionCheck(OBB& obb, AABB& aabb) {
    return CollisionCheck(aabb, obb);
};

Manifold FindCollisionFeatures(OBB& A, OBB& B){
    Manifold result;

    //result.colliding = CollisionCheck(A, B);
    return result;
};
