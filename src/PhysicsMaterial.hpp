#pragma once
#include <cstdint>

class PhysicsMaterial {
    public: 
        uint16_t id;

        PhysicsMaterial() {
            static uint16_t id_counter = 0;
            id = id_counter;
            id_counter++;
        };
};
