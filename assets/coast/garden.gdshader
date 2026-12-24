shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform float warmth = 0.;
uniform bool lantern = false;

void fragment() {
 vec3 c = COLOR.rgb;
 vec3 glow = vec3(0.);
 float gloss = .72;
 if (!FRONT_FACING) NORMAL = -NORMAL;
 if (lantern) {
  // Six shades of amber glass, framed in wrought iron and brass.
  if (c.r > .78 && c.g > .59 && c.b > .26) {
   glow = vec3(1., .352, .091) * c.rgb * (warmth * 5.6 + .035);
   gloss = .21;
  } else {
   METALLIC = .46;
   gloss = .37;
  }
 } else if (c.r > .97 && c.g < .01 && c.b > .97) {
  // The festoon bulbs use a distinct vertex colour in garden.glb.
  c = vec3(1., .83, .59) * (1. - warmth * .83);
  glow = vec3(1., .342, .067) * (warmth * 4.6 + .045);
  gloss = .24;
 } else if (c.g > c.r && c.g > c.b) {
  c *= .85;
  BACKLIGHT = c * .29;
 }
 ALBEDO = OUTPUT_IS_SRGB ? pow(c, vec3(.45455)) : c;
 EMISSION = OUTPUT_IS_SRGB ? pow(glow, vec3(.48)) : glow;
 ROUGHNESS = gloss;
}
