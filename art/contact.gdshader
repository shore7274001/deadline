shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
void fragment(){
 vec2 p=abs(UV-.5)*2.;
 float d=pow(p.x,2.5)+pow(p.y,2.5);
 ALBEDO=vec3(.004,.007,.011);
 ALPHA=(1.-smoothstep(.08,1.,d))*.74;
}
