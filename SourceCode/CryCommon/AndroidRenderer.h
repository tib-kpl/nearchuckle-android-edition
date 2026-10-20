// Android: the renderer the launcher chose, for the places that set r_Driver on their own.
// FC_RENDERER is "d3d9" for the Direct3D 9 renderer (drawn on Vulkan by DXVK), otherwise the
// OpenGL one (GL4ES or Zink) is used.
#pragma once

#if defined(__ANDROID__)
#include <stdlib.h>
#include <strings.h>

inline const char *AndroidRendererDriver()
{
	const char *szRenderer = getenv("FC_RENDERER");
	return (szRenderer && !strcasecmp(szRenderer, "d3d9")) ? "Direct3D9" : "OpenGL";
}
#endif
