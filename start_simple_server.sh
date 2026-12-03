#!/bin/bash

# Start simple conversation server for kAIwa app (fallback version)
echo "Starting simple conversation server..."

# Check if Python virtual environment exists
if [ ! -d "venv" ]; then
    echo "Creating Python virtual environment..."
    python3 -m venv venv
fi

# Activate virtual environment
echo "Activating virtual environment..."
source venv/bin/activate

# Install/upgrade basic requirements
echo "Installing/upgrading Python dependencies..."
pip install --upgrade pip
pip install flask flask-cors torch transformers

# Check if GPU is available
if python3 -c "import torch; print('CUDA available:', torch.cuda.is_available())"; then
    echo "GPU acceleration detected"
else
    echo "Using CPU"
fi

# Start the simple server
echo "Starting simple conversation server on http://localhost:8080"
echo "Press Ctrl+C to stop the server"

python3 simple_server.py