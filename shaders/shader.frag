#version 450
#extension GL_EXT_nonuniform_qualifier : require
layout(set = 1, binding = 0) uniform sampler2D texSamplers[];
layout(location = 0) in vec2 fragTexCoord;
layout(location = 1) flat in uint texIndex;
layout(location = 0) out vec4 outColor;

void main() {
    vec4 texColor = texture(texSamplers[nonuniformEXT(texIndex)], fragTexCoord);
    if (texColor.a < 0.5) {
        discard;
    };
    outColor = texColor;
}
