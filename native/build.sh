#!/bin/sh
# builds the C++ part for Linux and Windows. Needs a godot-cpp checkout (GODOT_CPP) and mingw-w64.
cd "$(dirname "$0")"; O="api_version=4.8 build_profile=$PWD/profile.json target=template_release -j2"
scons platform=linux $O & [ "$1" = linux ] || scons platform=windows use_mingw=yes $O & wait
