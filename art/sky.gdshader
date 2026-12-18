shader_type sky;
uniform sampler2D courtyard:filter_linear_mipmap,repeat_enable;
uniform sampler2D clouds:filter_linear_mipmap,repeat_enable;
void sky(){
 vec2 uv=SKY_COORDS+vec2(.12,0.);
 if(AT_CUBEMAP_PASS){
  COLOR=min(textureLod(courtyard,uv,0.).rgb*.56,vec3(6.));
 }else{
  uv.y=min(uv.y*.51,.246);
  vec3 cloud=max(vec3(.08),(textureLod(courtyard,uv,.5).rgb-vec3(.94))*1.46+vec3(.51,.55,.57));
  float density=texture(clouds,EYEDIR.xz*.19/(max(.0,EYEDIR.y)+.14)).r;
  cloud*=.51+.88*smoothstep(.29,.66,density);
  COLOR=mix(vec3(.31,.385,.44),cloud,smoothstep(.01,.39,EYEDIR.y));
 }
}
