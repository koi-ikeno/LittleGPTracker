#!/bin/bash

# Build script for Emscripten/Web version of LittleGPTracker
# Usage: ./build_web.sh [clean]

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${GREEN}======================================${NC}"
echo -e "${GREEN}LittleGPTracker - Web Build${NC}"
echo -e "${GREEN}======================================${NC}"

# Check if Emscripten is available
if ! command -v emcc &> /dev/null; then
    echo -e "${RED}Error: Emscripten (emcc) not found!${NC}"
    echo "Please install Emscripten SDK from: https://emscripten.org/docs/getting_started/downloads.html"
    echo "Or activate it with: source /path/to/emsdk/emsdk_env.sh"
    exit 1
fi

echo -e "${GREEN}Emscripten version:${NC}"
emcc --version | head -n 1

# Clean if requested
if [ "$1" = "clean" ]; then
    echo -e "${YELLOW}Cleaning build directory...${NC}"
    make PLATFORM=EMSCRIPTEN clean
    echo -e "${GREEN}Clean complete!${NC}"
    exit 0
fi

# Create resources directory if it doesn't exist
if [ ! -d "resources" ]; then
    echo -e "${YELLOW}Warning: resources directory not found${NC}"
    echo "Creating empty resources directory..."
    mkdir -p resources
fi

# Build
echo -e "${GREEN}Building for Web...${NC}"
make PLATFORM=EMSCRIPTEN

# Check if build was successful
if [ -f "lgpt.html" ]; then
    echo -e "${GREEN}======================================${NC}"
    echo -e "${GREEN}Build successful!${NC}"
    echo -e "${GREEN}======================================${NC}"
    echo ""
    echo "Output files:"
    echo "  - lgpt.html (main HTML file)"
    echo "  - lgpt.js (JavaScript)"
    echo "  - lgpt.wasm (WebAssembly binary)"
    echo "  - lgpt.data (preloaded files)"
    echo ""
    echo "To run locally:"
    echo "  1. Start a local web server in the projects directory:"
    echo "     python3 -m http.server 8000"
    echo "  2. Open http://localhost:8000/lgpt.html in your browser"
    echo ""
    echo -e "${YELLOW}Note: The application must be served via HTTP/HTTPS, not as a file:// URL${NC}"
else
    echo -e "${RED}Build failed! Check the output above for errors.${NC}"
    exit 1
fi
