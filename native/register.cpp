#include "core.h"
#include <gdextension_interface.h>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/godot.hpp>
using namespace godot;
static void init_mod(ModuleInitializationLevel l) { if (l == MODULE_INITIALIZATION_LEVEL_SCENE) GDREGISTER_CLASS(WorldCore); }
static void end_mod(ModuleInitializationLevel) {}
extern "C" GDExtensionBool GDE_EXPORT chakkar_init(GDExtensionInterfaceGetProcAddress p, const GDExtensionClassLibraryPtr l, GDExtensionInitialization *r) { GDExtensionBinding::InitObject o(p, l, r); o.register_initializer(init_mod); o.register_terminator(end_mod); o.set_minimum_library_initialization_level(MODULE_INITIALIZATION_LEVEL_SCENE); return o.init(); }
