#!/usr/bin/env bash
# Compile assets/shaders/*.frag to .qsb (Vulkan, OpenGL, GLES). The .qsb files are committed,
# so users don't need qt6-shadertools; run this after editing a shader.
set -e
cd "$(dirname "$0")/../assets/shaders"
for f in *.frag; do
    /usr/lib/qt6/bin/qsb --glsl "100 es,120,150" --hlsl 50 --msl 12 -o "$f.qsb" "$f"
    echo "built $f.qsb"
done
