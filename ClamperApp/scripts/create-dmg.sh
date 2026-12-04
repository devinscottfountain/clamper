#!/bin/bash
#
# Clamper DMG Installer Build Script
# Creates a professional DMG installer with drag-to-Applications UI
#
# Usage: ./scripts/create-dmg.sh [path/to/Clamper.app]
#
# If no app path is provided, it will look for:
#   1. ./build/Clamper.app
#   2. ~/Desktop/Clamper.app
#

set -e

# Script directory (for finding resources)
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

# Configuration
DMG_NAME="Clamper-Installer"
VOLUME_NAME="Clamper"
BACKGROUND_IMG="$PROJECT_DIR/Installer/background.png"
VOLUME_ICON="$PROJECT_DIR/Assets.xcassets/AppIcon.appiconset/clampericon@512w.png"

# Output location
OUTPUT_DIR="$PROJECT_DIR/build"
OUTPUT_DMG="$OUTPUT_DIR/${DMG_NAME}.dmg"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}=== Clamper DMG Installer Builder ===${NC}"
echo ""

# Find the app
if [ -n "$1" ]; then
    APP_PATH="$1"
elif [ -d "$PROJECT_DIR/build/Clamper.app" ]; then
    APP_PATH="$PROJECT_DIR/build/Clamper.app"
elif [ -d "$HOME/Desktop/Clamper.app" ]; then
    APP_PATH="$HOME/Desktop/Clamper.app"
else
    echo -e "${RED}Error: Clamper.app not found${NC}"
    echo ""
    echo "Please provide the path to Clamper.app:"
    echo "  ./scripts/create-dmg.sh /path/to/Clamper.app"
    echo ""
    echo "Or build the app first:"
    echo "  1. Open Xcode: Product > Archive"
    echo "  2. Distribute App > Copy App"
    echo "  3. Export to: $PROJECT_DIR/build/"
    exit 1
fi

# Verify app exists
if [ ! -d "$APP_PATH" ]; then
    echo -e "${RED}Error: App not found at: $APP_PATH${NC}"
    exit 1
fi

echo -e "${GREEN}Found app:${NC} $APP_PATH"

# Verify background image exists
if [ ! -f "$BACKGROUND_IMG" ]; then
    echo -e "${YELLOW}Warning: Background image not found. Creating it...${NC}"
    python3 "$SCRIPT_DIR/create_dmg_background.py"
fi

# Verify volume icon exists
if [ ! -f "$VOLUME_ICON" ]; then
    echo -e "${YELLOW}Warning: Volume icon not found at $VOLUME_ICON${NC}"
    VOLUME_ICON=""
fi

# Create output directory
mkdir -p "$OUTPUT_DIR"

# Remove existing DMG if present
if [ -f "$OUTPUT_DMG" ]; then
    echo -e "${YELLOW}Removing existing DMG...${NC}"
    rm -f "$OUTPUT_DMG"
fi

# Check if create-dmg is installed
if ! command -v create-dmg &> /dev/null; then
    echo -e "${RED}Error: create-dmg is not installed${NC}"
    echo "Install it with: brew install create-dmg"
    exit 1
fi

echo ""
echo -e "${BLUE}Creating DMG installer...${NC}"
echo ""

# Build the create-dmg command
CREATE_DMG_CMD=(
    create-dmg
    --volname "$VOLUME_NAME"
    --background "$BACKGROUND_IMG"
    --window-pos 200 120
    --window-size 660 400
    --icon-size 128
    --icon "Clamper.app" 180 200
    --app-drop-link 480 200
    --hide-extension "Clamper.app"
    --no-internet-enable
)

# Add volume icon if available
if [ -n "$VOLUME_ICON" ] && [ -f "$VOLUME_ICON" ]; then
    CREATE_DMG_CMD+=(--volicon "$VOLUME_ICON")
fi

# Add output and source
CREATE_DMG_CMD+=("$OUTPUT_DMG" "$APP_PATH")

# Execute create-dmg
"${CREATE_DMG_CMD[@]}"

# Check result
if [ -f "$OUTPUT_DMG" ]; then
    echo ""
    echo -e "${GREEN}=== Success! ===${NC}"
    echo ""
    echo "DMG created: $OUTPUT_DMG"
    echo "Size: $(du -h "$OUTPUT_DMG" | cut -f1)"
    echo ""
    echo "To test the installer:"
    echo "  open \"$OUTPUT_DMG\""
    echo ""
else
    echo -e "${RED}Error: DMG creation failed${NC}"
    exit 1
fi
