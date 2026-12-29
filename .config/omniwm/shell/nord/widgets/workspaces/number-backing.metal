float4 shade(float2 uv, constant OmniShader& shader) {
    float2 halfSize = shader.size * 0.5;
    float radius = min(shader.values.x, min(halfSize.x, halfSize.y));
    float2 inset = abs((uv - 0.5) * shader.size) - (halfSize - radius);
    // Signed distance to the rounded edge, negative on the inside.
    float distance = length(max(inset, 0.0)) + min(max(inset.x, inset.y), 0.0) - radius;
    float alpha = shader.values.z * (1.0 - smoothstep(-shader.values.y, 0.0, distance));
    return float4(0.0, 0.0, 0.0, alpha);
}
