# LittleGPTracker - Web Build (Emscripten)

This document describes how to build and run LittleGPTracker for the web using Emscripten.

## Prerequisites

### Install Emscripten SDK

1. Download and install the Emscripten SDK:
   ```bash
   git clone https://github.com/emscripten-core/emsdk.git
   cd emsdk
   ./emsdk install latest
   ./emsdk activate latest
   ```

2. Activate the Emscripten environment (you need to do this every time in a new terminal):
   ```bash
   source /path/to/emsdk/emsdk_env.sh
   ```

3. Verify installation:
   ```bash
   emcc --version
   ```

## Building

### Quick Build

Use the provided build script:

```bash
cd projects
./build_web.sh
```

### Manual Build

If you prefer to build manually:

```bash
cd projects
make PLATFORM=EMSCRIPTEN
```

### Clean Build

To clean the build directory:

```bash
./build_web.sh clean
# or
make PLATFORM=EMSCRIPTEN clean
```

## Output Files

After a successful build, you'll find these files in the `projects` directory:

- **lgpt.html** - Main HTML file to open in your browser
- **lgpt.js** - JavaScript glue code
- **lgpt.wasm** - WebAssembly binary (the actual application)
- **lgpt.data** - Preloaded resources (if any)

## Running

### Local Development Server

You **must** serve the files via HTTP/HTTPS (not as `file://` URLs due to browser security restrictions).

#### Option 1: Python HTTP Server

```bash
cd projects
python3 -m http.server 8000
```

Then open http://localhost:8000/lgpt.html in your browser.

#### Option 2: Node.js HTTP Server

```bash
cd projects
npx http-server -p 8000
```

Then open http://localhost:8000/lgpt.html in your browser.

#### Option 3: PHP Built-in Server

```bash
cd projects
php -S localhost:8000
```

Then open http://localhost:8000/lgpt.html in your browser.

### Browser Compatibility

The web version works best in modern browsers:

- ✅ Chrome/Chromium (recommended)
- ✅ Firefox
- ✅ Safari
- ✅ Edge

**Note:** Ensure your browser supports WebAssembly and Web Audio API.

## Controls

The web version uses the same keyboard controls as the desktop version. You can also use:

- **F11** - Toggle fullscreen mode
- **Mouse/Touch** - Click on the canvas to focus keyboard input

## Troubleshooting

### Build Errors

#### "emcc not found"
Make sure you've activated the Emscripten environment:
```bash
source /path/to/emsdk/emsdk_env.sh
```

#### Memory Issues
If you encounter out-of-memory errors during runtime, you can adjust the memory settings in `Makefile.EMSCRIPTEN`:
```makefile
-s TOTAL_MEMORY=134217728  # Increase to 128MB
```

### Runtime Issues

#### Black Screen
- Check the browser console (F12) for errors
- Make sure you're serving via HTTP/HTTPS, not opening as a file
- Verify all `.wasm`, `.js`, and `.data` files are in the same directory

#### No Audio
- Check if your browser supports Web Audio API
- Some browsers require user interaction before playing audio - click on the page first
- Check browser audio permissions

#### Performance Issues
- Try using Chrome for best performance
- Close other browser tabs to free up resources
- The debug build (`-g` flag) is slower; use release build (`-O3`)

## Build Configuration

### Optimization Levels

You can adjust optimization in `Makefile.EMSCRIPTEN`:

- **-O0**: No optimization (fastest build, slowest runtime)
- **-O1**: Basic optimization
- **-O2**: More optimization
- **-O3**: Maximum optimization (recommended for release)
- **-Oz**: Optimize for size

### Debug Build

To enable debug mode, edit `Makefile.EMSCRIPTEN` and uncomment the debug CFLAGS line:

```makefile
CFLAGS := -g -DCPP_MEMORY -Wall -I$(PWD)/../sources \
    -s USE_SDL=1 -s ALLOW_MEMORY_GROWTH=1 -s ASSERTIONS=1 -D_DEBUG
```

Debug builds include:
- Source maps for debugging
- Assertions
- Better error messages
- Slower performance

## Known Limitations

1. **No MIDI Support**: Hardware MIDI is not available in web browsers (uses DummyMidi)
2. **File System**: Uses Emscripten's virtual file system (IDBFS for persistence is possible but not yet implemented)
3. **Audio Latency**: May be higher than native builds depending on browser implementation
4. **Mobile Support**: Touch controls are basic; physical keyboard recommended

## Deployment

To deploy your web build:

1. Copy these files to your web server:
   - `lgpt.html`
   - `lgpt.js`
   - `lgpt.wasm`
   - `lgpt.data` (if present)

2. Ensure your web server serves:
   - `.wasm` files with MIME type `application/wasm`
   - `.data` files with MIME type `application/octet-stream`

3. For better performance, enable compression (gzip/brotli) on your web server for `.js` and `.wasm` files.

## Technical Details

### Architecture

The web build uses:
- **Emscripten** - Compiles C++ to WebAssembly
- **SDL 1.2** - Emscripten's SDL compatibility layer (rendered to HTML5 Canvas)
- **Web Audio API** - For audio output (via SDL Audio)
- **DummyMidi** - Placeholder for MIDI (hardware MIDI not supported)

### Source Files

The web build reuses the DEB (Debian/Linux) adapter:
- `sources/Adapters/DEB/Main/DEBmain.cpp`
- `sources/Adapters/DEB/System/DEBSystem.cpp`
- `sources/Adapters/SDL/*` - SDL abstraction layer
- `sources/Adapters/Unix/FileSystem/*` - File system operations
- `sources/Adapters/Dummy/Midi/*` - Dummy MIDI (no hardware MIDI)

## Contributing

To improve the web build:

1. Fork the repository
2. Make your changes
3. Test thoroughly in multiple browsers
4. Submit a pull request

Potential improvements:
- Add IndexedDB persistence for project files
- Implement Web MIDI API support
- Optimize memory usage
- Add touch-friendly UI controls
- Progressive Web App (PWA) support

## License

Same as the main LittleGPTracker project.

## Links

- [Emscripten Documentation](https://emscripten.org/docs/)
- [SDL Emscripten Port](https://wiki.libsdl.org/SDL2/README/emscripten)
- [WebAssembly](https://webassembly.org/)
