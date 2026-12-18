# CMake config shim for the header-only Vulkan Memory Allocator.
# Gentoo's dev-libs/vma installs vk_mem_alloc.h to /usr/include but ships no
# CMake package config.
add_library(GPUOpen::VulkanMemoryAllocator INTERFACE IMPORTED)
set_target_properties(GPUOpen::VulkanMemoryAllocator PROPERTIES
	INTERFACE_SYSTEM_INCLUDE_DIRECTORIES "/usr/include"
)
set(VulkanMemoryAllocator_VERSION "3.5.0")
set(VulkanMemoryAllocator_FOUND TRUE)
