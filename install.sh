#!/bin/bash
#
# install.sh - Install burn-subs and its dependencies
#

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VENV_DIR="$SCRIPT_DIR/.venv"

echo "=== burn-subs installer ==="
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

# Create virtual environment
echo
echo "Creating Python virtual environment..."
python3 -m venv "$VENV_DIR"

# Activate venv
source "$VENV_DIR/bin/activate"

# Upgrade pip
echo "Upgrading pip..."
pip install --upgrade pip --quiet

# Install PyTorch (CUDA 12.1 wheels only up to Python 3.12; use default index for 3.13)
echo
echo "Installing PyTorch (with CUDA support if available)..."
if [ "$PYTHON_VERSION" = "3.13" ]; then
  pip install torch torchvision torchaudio --quiet
else
  pip install torch torchvision torchaudio --index-url https://download.pytorch.org/whl/cu121 --quiet
fi

# Install openai-whisper
echo "Installing Whisper..."
pip install openai-whisper --quiet

# Make burn-subs executable and add shebang for venv python
chmod +x "$SCRIPT_DIR/burn-subs"

# Create wrapper script that uses the venv
cat > "$SCRIPT_DIR/burn-subs-wrapper" << 'EOF'
#!/bin/bash
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
exec "$SCRIPT_DIR/.venv/bin/python" "$SCRIPT_DIR/burn-subs.py" "$@"
EOF

chmod +x "$SCRIPT_DIR/burn-subs-wrapper"

# Replace burn-subs with wrapper functionality
mv "$SCRIPT_DIR/burn-subs" "$SCRIPT_DIR/burn-subs.py"
mv "$SCRIPT_DIR/burn-subs-wrapper" "$SCRIPT_DIR/burn-subs"

echo
echo "=== Installation complete ==="
echo
echo "Usage:"
echo "  $SCRIPT_DIR/burn-subs input_video.mp4"
echo
echo "Or add to PATH:"
echo "  export PATH=\"$SCRIPT_DIR:\$PATH\""
echo "  burn-subs input_video.mp4"
echo
echo "Note: The Whisper model (~3GB) will be downloaded on first run."
