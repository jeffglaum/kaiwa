#!/bin/bash

# Start Phi-4 local LLM server for kAIwa app
echo "Starting Phi-4 local LLM server..."

# Check if Python virtual environment exists
if [ ! -d "venv" ]; then
    echo "Creating Python virtual environment..."
    python3 -m venv venv
fi

# Activate virtual environment
echo "Activating virtual environment..."
source venv/bin/activate

# Install/upgrade requirements
echo "Installing/upgrading Python dependencies..."
pip install --upgrade pip
pip install -r requirements.txt

# Check if GPU is available
if python3 -c "import torch; print('CUDA available:', torch.cuda.is_available())"; then
    echo "GPU acceleration detected"
else
    echo "Using CPU - this will be slower"
fi

# Try to start the Phi-4 server first
echo "Attempting to start Phi-4 server on http://localhost:8080"
echo "This may take a few minutes to load the model on first run..."

if python3 phi4_server.py; then
    echo "Phi-4 server started successfully"
else
    echo "Phi-4 server failed to start. Trying simple fallback server..."
    echo "Starting simple conversation server on http://localhost:8080"
    python3 simple_server.py
fi