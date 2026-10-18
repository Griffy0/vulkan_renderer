#pragma once
#include <vector>
#include "GameObject.hpp"
#include "PhysicsConnector.hpp"

class PhysicsHandler {
    public:
        std::vector<PhysicsConnector> connections;
        float gravity = 9.8;

        void init();
        bool tick(float deltaTime);
        void end();
        void addGameObject(GameObject* gameObject);
        void updateGameObject(GameObject* gameObject, float deltaTime);
        void addConnection(GameObject& a, GameObject& b);

    private:
        std::vector<GameObject*> gameObjects;
};
