#!/bin/bash

# Setup script for local Whisper server
echo "Setting up local Whisper server for Japanese speech-to-text..."

# Check if Python 3 is installed
if ! command -v python3 &> /dev/null; then
    echo "Error: Python 3 is required but not installed."
    echo "Please install Python 3.8 or later and try again."
    exit 1
fi

# Create virtual environment
echo "Creating virtual environment..."
python3 -m venv whisper_env

# Activate virtual environment
echo "Activating virtual environment..."
source whisper_env/bin/activate

# Upgrade pip
echo "Upgrading pip..."
pip install --upgrade pip

# Install dependencies
echo "Installing Python dependencies..."
pip install -r requirements.txt

echo ""
echo "Setup complete! To start the Whisper server:"
echo "1. Activate the virtual environment: source whisper_env/bin/activate"
echo "2. Run the server: python whisper_server.py"
echo ""
echo "The server will download the Whisper medium model on first run (about 1.5GB)"
echo "Server will be available at http://localhost:5000"