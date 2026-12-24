// A Vulkan layer that throws every "draw" and "compute" order away before the driver sees it.
// For checks that only need what the ENGINE counts (draw calls): culling, hiding, batching and counting all happen
// in Godot, on the processor. Without a graphics chip the painting took most of the time, and nobody looks at it.
// Never use it for pictures: they stay empty. Built by build.sh, switched on by VK_INSTANCE_LAYERS.
#include <string.h>
#include <vulkan/vulkan.h>
#include <vulkan/vk_layer.h>

#define OUT __attribute__((visibility("default"))) VKAPI_ATTR

static PFN_vkGetInstanceProcAddr next_instance;
static PFN_vkGetDeviceProcAddr next_device;

static VKAPI_ATTR void VKAPI_CALL draw(VkCommandBuffer c, uint32_t v, uint32_t n, uint32_t fv, uint32_t fi) {}
static VKAPI_ATTR void VKAPI_CALL draw_indexed(VkCommandBuffer c, uint32_t i, uint32_t n, uint32_t fi, int32_t vo, uint32_t f) {}
static VKAPI_ATTR void VKAPI_CALL draw_indirect(VkCommandBuffer c, VkBuffer b, VkDeviceSize o, uint32_t n, uint32_t s) {}
static VKAPI_ATTR void VKAPI_CALL draw_count(VkCommandBuffer c, VkBuffer b, VkDeviceSize o, VkBuffer cb, VkDeviceSize co, uint32_t m, uint32_t s) {}
static VKAPI_ATTR void VKAPI_CALL dispatch(VkCommandBuffer c, uint32_t x, uint32_t y, uint32_t z) {}
static VKAPI_ATTR void VKAPI_CALL dispatch_indirect(VkCommandBuffer c, VkBuffer b, VkDeviceSize o) {}

static VKAPI_ATTR VkResult VKAPI_CALL create_instance(const VkInstanceCreateInfo *info, const VkAllocationCallbacks *a, VkInstance *out) {
	VkLayerInstanceCreateInfo *l = (VkLayerInstanceCreateInfo *)info->pNext;
	while (l && !(l->sType == VK_STRUCTURE_TYPE_LOADER_INSTANCE_CREATE_INFO && l->function == VK_LAYER_LINK_INFO))
		l = (VkLayerInstanceCreateInfo *)l->pNext;
	if (!l) return VK_ERROR_INITIALIZATION_FAILED;
	next_instance = l->u.pLayerInfo->pfnNextGetInstanceProcAddr;
	l->u.pLayerInfo = l->u.pLayerInfo->pNext;
	return ((PFN_vkCreateInstance)next_instance(NULL, "vkCreateInstance"))(info, a, out);
}

static VkInstance the_instance;

static VKAPI_ATTR VkResult VKAPI_CALL create_device(VkPhysicalDevice p, const VkDeviceCreateInfo *info, const VkAllocationCallbacks *a, VkDevice *out) {
	VkLayerDeviceCreateInfo *l = (VkLayerDeviceCreateInfo *)info->pNext;
	while (l && !(l->sType == VK_STRUCTURE_TYPE_LOADER_DEVICE_CREATE_INFO && l->function == VK_LAYER_LINK_INFO))
		l = (VkLayerDeviceCreateInfo *)l->pNext;
	if (!l) return VK_ERROR_INITIALIZATION_FAILED;
	PFN_vkGetInstanceProcAddr gi = l->u.pLayerInfo->pfnNextGetInstanceProcAddr;
	next_device = l->u.pLayerInfo->pfnNextGetDeviceProcAddr;
	l->u.pLayerInfo = l->u.pLayerInfo->pNext;
	return ((PFN_vkCreateDevice)gi(the_instance, "vkCreateDevice"))(p, info, a, out);
}

static const struct { const char *name; PFN_vkVoidFunction f; } DROPPED[] = {
	{"vkCmdDraw", (PFN_vkVoidFunction)draw},
	{"vkCmdDrawIndexed", (PFN_vkVoidFunction)draw_indexed},
	{"vkCmdDrawIndirect", (PFN_vkVoidFunction)draw_indirect},
	{"vkCmdDrawIndexedIndirect", (PFN_vkVoidFunction)draw_indirect},
	{"vkCmdDrawIndirectCount", (PFN_vkVoidFunction)draw_count},
	{"vkCmdDrawIndexedIndirectCount", (PFN_vkVoidFunction)draw_count},
	{"vkCmdDrawIndirectCountKHR", (PFN_vkVoidFunction)draw_count},
	{"vkCmdDrawIndexedIndirectCountKHR", (PFN_vkVoidFunction)draw_count},
	{"vkCmdDispatch", (PFN_vkVoidFunction)dispatch},
	{"vkCmdDispatchIndirect", (PFN_vkVoidFunction)dispatch_indirect},
};

OUT PFN_vkVoidFunction VKAPI_CALL no_paint_device(VkDevice d, const char *name) {
	if (!strcmp(name, "vkGetDeviceProcAddr")) return (PFN_vkVoidFunction)no_paint_device;
	for (unsigned i = 0; i < sizeof DROPPED / sizeof *DROPPED; i++)
		if (!strcmp(name, DROPPED[i].name)) return DROPPED[i].f;
	return next_device ? next_device(d, name) : NULL;
}

OUT PFN_vkVoidFunction VKAPI_CALL no_paint_instance(VkInstance in, const char *name) {
	if (in) the_instance = in;
	if (!strcmp(name, "vkGetInstanceProcAddr")) return (PFN_vkVoidFunction)no_paint_instance;
	if (!strcmp(name, "vkCreateInstance")) return (PFN_vkVoidFunction)create_instance;
	if (!strcmp(name, "vkCreateDevice")) return (PFN_vkVoidFunction)create_device;
	if (!strcmp(name, "vkGetDeviceProcAddr")) return (PFN_vkVoidFunction)no_paint_device;
	for (unsigned i = 0; i < sizeof DROPPED / sizeof *DROPPED; i++)
		if (!strcmp(name, DROPPED[i].name)) return DROPPED[i].f;
	return next_instance ? next_instance(in, name) : NULL;
}
