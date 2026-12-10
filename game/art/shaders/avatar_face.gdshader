shader_type spatial;
// The face's eyes, lids, lips and brows (AVA-012): the body's shading, without receiving shadows. They sit a
// millimetre or two off the head, finer than the shadow map can tell apart, so the nose and brow ridge shadowed them
// in almost any light (cold grey-blue lips and brows); the head round them carries the light and shade.
render_mode shadows_disabled;
#include "res://game/art/shaders/avatar_body.gdshaderinc"
