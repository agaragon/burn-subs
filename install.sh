#!/bin/bash
#
# install.sh - Install burn-subs and its dependencies to a PATH location
#

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PREFIX="${PREFIX:-$HOME/.local}"
INSTALL_DIR="$PREFIX/share/burn-subs"
BIN_DIR="$PREFIX/bin"
VENV_DIR="$INSTALL_DIR/.venv"

echo "=== burn-subs installer ==="
echo "Install prefix: $PREFIX"
echo

# Check for Python 3
if ! command -v python3 &> /dev/null; then
    echo "Error: Python 3 is required but not installed."
    exit 1
fi

PYTHON_VERSION=$(python3 -c 'import sys; print(f"{sys.version_info.major}.{sys.version_info.minor}")')
echo "Found Python $PYTHON_VERSION"

# Check for ffmpeg
if ! command -v ffmpeg &> /dev/null; then
    echo
    echo "Error: ffmpeg is not installed."
    echo "Please install it with your package manager:"
    echo "  Arch Linux: sudo pacman -S ffmpeg"
    echo "  Ubuntu/Debian: sudo apt install ffmpeg"
    echo "  Fedora: sudo dnf install ffmpeg"
    exit 1
fi

FFMPEG_VERSION=$(ffmpeg -version | head -n1 | awk '{print $3}')
echo "Found ffmpeg $FFMPEG_VERSION"

# Resolve Python script (source may be burn-subs or burn-subs.py)
PY_SRC="$SCRIPT_DIR/burn-subs.py"
[ -f "$PY_SRC" ] || PY_SRC="$SCRIPT_DIR/burn-subs"
if ! [ -f "$PY_SRC" ]; then
    echo "Error: burn-subs Python script not found in $SCRIPT_DIR"
    exit 1
fi

# Create install directories
echo
echo "Installing to $INSTALL_DIR..."
mkdir -p "$INSTALL_DIR" "$BIN_DIR"
cp "$PY_SRC" "$INSTALL_DIR/burn-subs.py"

# Create virtual environment
echo "Creating Python virtual environment..."
python3 -m venv "$VENV_DIR"
source "$VENV_DIR/bin/activate"

# Upgrade pip and install dependencies
echo "Upgrading pip..."
pip install --upgrade pip --quiet

echo "Installing PyTorch (with CUDA support if available)..."
if [ "$PYTHON_VERSION" = "3.13" ]; then
  pip install torch torchvision torchaudio --quiet
else
  pip install torch torchvision torchaudio --index-url https://download.pytorch.org/whl/cu121 --quiet
fi

echo "Installing Whisper..."
pip install openai-whisper --quiet

# Install launcher in bin
cat > "$BIN_DIR/burn-subs" << EOF
#!/bin/bash
exec "$VENV_DIR/bin/python" "$INSTALL_DIR/burn-subs.py" "\$@"
EOF
chmod +x "$BIN_DIR/burn-subs"

echo
echo "=== Installation complete ==="
echo
echo "  burn-subs installed to: $BIN_DIR/burn-subs"
echo
if [[ ":$PATH:" != *":$BIN_DIR:"* ]]; then
    echo "Add to PATH (e.g. in ~/.bashrc or ~/.profile):"
    echo "  export PATH=\"\$PATH:$BIN_DIR\""
    echo
fi
echo "Usage:"
echo "  burn-subs input_video.mp4"
echo
echo "Note: The Whisper model (~3GB) will be downloaded on first run."
