#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
mkdir -p .build
swiftc -O -module-cache-path .build/modules Sources/{Art,Motion,Renderer,Original,Gait,Curls,Coffee,Card}.swift Tools/Checks.swift Tools/main.swift -o .build/render
.build/render
