shader_type spatial;
uniform sampler2D tar:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D broken:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D stone:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D metal:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D tar_n:hint_normal,repeat_enable,filter_linear_mipmap;
uniform sampler2D broken_n:hint_normal,repeat_enable,filter_linear_mipmap;
uniform sampler2D stone_n:hint_normal,repeat_enable,filter_linear_mipmap;
uniform sampler2D metal_n:hint_normal,repeat_enable,filter_linear_mipmap;
uniform sampler2D tar_a:repeat_enable,filter_linear_mipmap;
uniform sampler2D broken_a:repeat_enable,filter_linear_mipmap;
uniform sampler2D stone_a:repeat_enable,filter_linear_mipmap;
uniform sampler2D metal_a:repeat_enable,filter_linear_mipmap;
varying vec3 world;
varying vec3 axis;
varying flat float kind;
varying flat vec3 tint;
void vertex(){
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 axis=normalize(mat3(MODEL_MATRIX)*NORMAL);
 kind=INSTANCE_CUSTOM.x;
 tint=pow(COLOR.rgb,vec3(2.2));
}
void fragment(){
 bool top=abs(axis.y)>.56;
 vec2 p=top?world.xz:vec2(world.x+world.z,world.y);
 vec2 uv=p*.27;
 float grain=texture(stone,uv).g;
 NORMAL_MAP=vec3(.5,.5,1.);
 ROUGHNESS=.73;
 if(kind==1. || kind==2.){
  vec2 st=p*.205;
  vec2 b=vec2(-p.y,p.x)*.157;
  float patch=texture(stone,p*.043).r;
  float blend=smoothstep(.138,.29,patch+grain*.08);
  vec3 base=mix(texture(tar,st).rgb,texture(broken,b).rgb,blend);
  vec3 arm=mix(texture(tar_a,st).rgb,texture(broken_a,b).rgb,blend);
  vec2 bump=texture(broken_n,b).xy-.5;
  vec2 slope=mix(texture(tar_n,st).xy-.5,vec2(bump.y,-bump.x),blend);
  float wet=smoothstep(.172,.235,textureLod(stone,p*.062+.357,3.7).r+patch*.18-base.r*.26);
  base=mix(vec3(dot(base,vec3(.3,.56,.14))),base,.31)*vec3(.6,.67,.78);
  ALBEDO=base*(1.-wet*.56);
  ROUGHNESS=mix(max(.49,arm.g*.83),.108,wet);
  NORMAL_MAP=vec3(.5+slope*(1.-wet*.93)*.86,1.);
  AO=arm.r;
  if(kind==2.){
   float paint=smoothstep(.09,.27,grain+base.g);
   ALBEDO=mix(ALBEDO,tint*.6,paint*.85);
   ROUGHNESS=mix(ROUGHNESS,.51,paint);
  }
 }else if(kind==3. && !top){
  vec2 q=p/vec2(1.64,3.35);
  vec2 f=abs(fract(q)-.5);
  vec2 aa=clamp(fwidth(q),vec2(.001),vec2(.11));
  vec2 frame=1.-smoothstep(vec2(.46,.353)-aa,vec2(.46,.353)+aa,f);
  float pane=frame.x*frame.y;
  float lit=fract(sin(dot(floor(q),vec2(13.74,71.83)))*2121.33);
  vec3 stone_c=tint*(grain*1.86+.35);
  vec3 glass=vec3(.034,.049,.06)*(.51+lit*.9+grain*.65);
  if(lit>.85)glass+=vec3(.037)*smoothstep(.2,.29,fract(q.y));
  ALBEDO=mix(stone_c,glass,pane);
  ROUGHNESS=mix(.77,.25,pane);
  METALLIC=pane*.41;
  EMISSION=vec3(.84,.54,.27)*step(.967,lit)*pane*.38;
 }else if(kind==4.||kind==7.){
  vec2 m=p*vec2(.51,-.51);
  vec3 arm=texture(metal_a,m).rgb;
  vec3 base=texture(metal,m).rgb;
  ALBEDO=tint*(.37+base.g*3.)+base*smoothstep(.1,.25,base.r-base.g)*.14;
  METALLIC=.25+.43*arm.b;
  ROUGHNESS=max(.36,arm.g);
  AO=arm.r;
  NORMAL_MAP=texture(metal_n,m).rgb;
  if(kind==7.){
   float h=p.y*9.;
   ALBEDO*=1.-smoothstep(.29,.49,abs(fract(h)-.5))*.58;
   NORMAL_MAP=vec3(.5,.5+sin(h*6.283)*.24,1.);
  }
 }else if(kind==5.){
  ALBEDO=tint*(.52+grain);
  ROUGHNESS=.17;
  METALLIC=.55;
 }else if(kind==6.){
  EMISSION=tint*1.85;
  ALBEDO=tint;
 }else{
  vec2 tile=abs(fract(p*.68)-.5);
  float seam=kind==8.?smoothstep(.487,.498,max(tile.x,tile.y)):0.;
  vec3 arm=texture(stone_a,uv).rgb;
  ALBEDO=tint*(.32+texture(stone,uv).rgb*2.95)*(1.-.5*seam);
  ALBEDO*=.72+.28*smoothstep(.0,.9,world.y);
  NORMAL_MAP=texture(stone_n,uv).rgb;
  NORMAL_MAP_DEPTH=.78;
  AO=arm.r;
  ROUGHNESS=max(.42,arm.g*.91);
 }
}
