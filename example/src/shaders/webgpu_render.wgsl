struct Uniforms {
    time: f32,
    aspect: f32,
    pad0: f32,
    pad1: f32,
};

@group(0) @binding(0)
var<uniform> u: Uniforms;

struct VertexIn {
    @location(0) pos: vec2<f32>,
    @location(1) color: vec3<f32>,
};

struct VertexOut {
    @builtin(position) position: vec4<f32>,
    @location(0) color: vec3<f32>,
};

@vertex
fn vs_main(in: VertexIn) -> VertexOut {
    let c = cos(u.time);
    let s = sin(u.time);
    let rotated = vec2<f32>(
        in.pos.x * c - in.pos.y * s,
        in.pos.x * s + in.pos.y * c,
    );
    var out: VertexOut;
    out.position = vec4<f32>(rotated.x / max(u.aspect, 0.1), rotated.y, 0.0, 1.0);
    out.color = in.color;
    return out;
}

@fragment
fn fs_main(in: VertexOut) -> @location(0) vec4<f32> {
    let pulse = 0.85 + 0.15 * sin(u.time * 2.0);
    return vec4<f32>(in.color * pulse, 1.0);
}
