struct Camera {
    eye: vec4<f32>, right: vec4<f32>, up: vec4<f32>, forward: vec4<f32>, params: vec4<f32>,
};
@group(0) @binding(0) var<uniform> camera: Camera;
struct Out {
    @builtin(position) position: vec4<f32>,
    @location(0) world: vec3<f32>,
    @location(1) color: vec3<f32>,
    @location(2) kind: f32,
};
@vertex fn vs_main(@location(0) pos: vec3<f32>, @location(1) color: vec3<f32>, @location(2) kind: f32) -> Out {
    let rel = pos-camera.eye.xyz;
    let z = dot(rel,camera.forward.xyz);
    var o: Out;
    let n = 0.5; let f = 850.0;
    o.position=vec4<f32>(dot(rel,camera.right.xyz)/(camera.params.x*camera.params.y),dot(rel,camera.up.xyz)/camera.params.y, f/(f-n)*z-f*n/(f-n),z);
    o.world=pos; o.color=color; o.kind=kind;
    return o;
}
fn hash(p:vec2<f32>)->f32 {return fract(sin(dot(p,vec2<f32>(127.1,311.7)))*43758.5453);}
@fragment fn fs_main(i:Out)->@location(0) vec4<f32>{
    let p=i.world;
    var color=i.color;
    let geometric_normal=normalize(cross(dpdx(p),dpdy(p)));
    if i.kind<0.5 {
        // Flat geometric normal; soften the lighting bands, no ink outlines.
        var n=geometric_normal;
        if n.y<0.0 {n=-n;}
        let l=max(dot(n,normalize(vec3<f32>(-0.55,0.43,0.72))),0.0);
        let bands=0.38+0.22*smoothstep(0.2,0.4,l)+0.28*smoothstep(0.58,0.8,l);
        let grain=hash(floor(p.xz*2.0));
        color*=vec3<f32>(bands*1.16,bands,bands*0.84)+0.1;
        color*=0.91+0.16*grain;
        color+=vec3<f32>(0.04,0.065,0.09)*(1.0-l);
    }
    if i.kind>1.5 { // river; stylized ripples, no screen-space reflections
        let wave=0.5+0.5*sin(p.z*1.2+p.x*.7+camera.params.z*2.0);
        color+=vec3<f32>(0.08,0.12,0.12)*smoothstep(0.83,1.0,wave);
    }
    let dist=length(p-camera.eye.xyz);
    let fog=smoothstep(100.0,620.0,dist);
    color=mix(color,vec3<f32>(0.52,0.61,0.64),fog*0.92);
    color=clamp(color,vec3<f32>(0.0),vec3<f32>(1.0));
    if camera.params.w>0.5 {
        color=select(1.055*pow(color,vec3<f32>(1.0/2.4))-vec3<f32>(0.055),color*12.92,color<=vec3<f32>(0.0031308));
    }
    return vec4<f32>(color,1.0);
}
