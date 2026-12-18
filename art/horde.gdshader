shader_type spatial;
render_mode cull_disabled;
uniform sampler2D skin:source_color,filter_linear_mipmap;
uniform sampler2D detail:hint_normal,filter_linear_mipmap;
uniform bool crawler=false;
uniform bool robe=false;
uniform bool office=false;
varying vec4 state;
varying vec3 tint;
mat2 rot(float a){return mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));}
void vertex(){
 vec3 p=VERTEX;
 state=INSTANCE_CUSTOM;
 tint=COLOR.rgb;
 float t=state.x;
 float side=sign(p.x);
 float gait=state.y;
 float attack=state.z;
 float stride=sin(t)*gait*side;
 float torso=smoothstep(-.12,.25,p.y);
 if(crawler){
  float limb=smoothstep(.21,.6,abs(p.x));
  p.z+=limb*stride*.31+torso*attack*.32;
  p.y+=limb*max(0.,cos(t)*side)*.18*gait+.065*sin(t*2.)*torso;
  p.x+=.087*sin(t)*torso;
 }else{
  if(office && p.y<-.91)p.y=-.96;
  float hand=smoothstep(-.32,-.14,p.y)*smoothstep(.20,.304,abs(p.x))*(1.-smoothstep(.34,.55,p.y));
  float leg=(1.-smoothstep(-.17,.02,p.y))*(1.-hand);
  float bend=max(0.,side*cos(t))*gait;
  float knee=(robe?.25:1.)*leg*(1.-smoothstep(-.55,-.35,p.y));
  float angle=stride*(robe?.09:.43)*leg;
  p.yz=rot(bend*.62*knee)*(p.yz-vec2(-.48,0.))+vec2(-.48,0.);
  p.yz=rot(angle)*(p.yz-vec2(-.055,0.))+vec2(-.055,0.);
  p.y+=leg*bend*.041;
  float reach=hand*(-.87+.14*side+.28*stride-attack*.91)*(robe?.47:1.);
  p.yz=rot(reach)*(p.yz-vec2(.46,.0))+vec2(.46,.0);
  float lean=(.115+attack*.36-state.w*.24+.035*cos(t*2.))*smoothstep(-.18,.28,p.y);
  p.yz=rot(lean)*p.yz;
  NORMAL.yz=rot(lean+reach+angle)*NORMAL.yz;
  p.xz=rot(.14*stride*side*torso)*p.xz;
  p.x+=sin(t)*torso*.044;
  p.y-=abs(sin(t))*.035*gait;
 }
 VERTEX=p;
}
void fragment(){
 vec3 c=texture(skin,UV).rgb*tint;
 ALBEDO=mix(c,vec3(.69,.17,.065),state.w*.58);
 ROUGHNESS=.79;
 NORMAL_MAP=texture(detail,UV).rgb;
 NORMAL_MAP_DEPTH=.59;
 BACKLIGHT=vec3(.048,.035,.026);
 EMISSION=c*.087+vec3(.58,.045,.008)*state.w;
}
