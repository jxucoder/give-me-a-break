#!/usr/bin/env bash
# Inspect the Git index so a staged file is checked even after a local edit.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
shopt -s nocasematch
while IFS= read -r -d '' path; do
    case "/$path" in
        */PrivateThemes/*|*/Companions/*|*/PrivateCompanions/*|*/GiveMeABreak-PrivateStudio/*|*/cloudflare/*|*/Anatomy*/*|*/Expressions/*|*/Ginger-Maple*|*/companions.html|*/studio.js|*/sculpt.py|*/atlas.png|*.blend*|*.glb|*.gltf|*.bin|*.groom|*.fbx|*.usdz|*.abc|*.glsl|*.vert|*.frag|*.wgsl)
            printf 'Private theme material cannot be committed: %s\n' "$path" >&2
            exit 1
            ;;
    esac
done < <(git ls-files -z)

# Catch renamed standalone scenes, Blender generators and WebGL shader sources.
if git grep --cached -IlE 'data:application/octet-stream;base64,|(^|[[:space:]])(from|import) bpy([.[:space:]]|$)|new [[:alnum:]_]+\.ShaderMaterial\(' -- . ':!scripts/check-private-material.sh'; then
    echo 'Possible private generator or embedded scene in the index.' >&2
    exit 1
else
    status=$?
    [[ $status -eq 1 ]] || exit "$status"
fi
