// Opaque skin. Writing ALPHA anywhere, even behind an if, would make every creature translucent and unsorted.
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "hide.gdshaderinc"
