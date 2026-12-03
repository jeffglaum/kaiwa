# Local Phi-4 Integration for kAIwa

This update replaces the OpenAI GPT-3.5-turbo model with a local Microsoft Phi-4-mini-instruct model to provide conversational responses in the kAIwa language learning app.

## Changes Made

### 1. Local Phi-4 Server (`phi4_server.py`)
- Flask-based HTTP server that hosts the Phi-4 model locally
- Provides OpenAI-compatible API endpoints
- Maintains conversation context across interactions
- Uses CORS to allow web requests from the Flutter app

### 2. Updated LLM Service (`kaiwa_app/web/llm_service.js`)
- Modified to connect to local Phi-4 server instead of OpenAI API
- Removed API key requirement
- Added server health checks
- Improved error handling for local server connection

### 3. Dependencies (`requirements.txt`)
- Added `transformers` library for Hugging Face model support
- Added `accelerate` for optimized model loading

### 4. Scripts
- `start_phi4_server.sh`: Easy startup script for the Phi-4 server
- `test_phi4_server.py`: Test script to verify server functionality

## Setup Instructions

### 1. Install Dependencies
```bash
# Create and activate virtual environment
python3 -m venv venv
source venv/bin/activate

# Install requirements
pip install -r requirements.txt
```

### 2. Start the Phi-4 Server
```bash
# Using the startup script (recommended)
./start_phi4_server.sh

# Or manually
python3 phi4_server.py
```

The server will:
- Download the Phi-4 model on first run (this may take several minutes)
- Start listening on `http://localhost:8080`
- Print status messages to the console

### 3. Test the Server
```bash
# In another terminal
python3 test_phi4_server.py
```

### 4. Run the kAIwa App
Start your Flutter web app as usual. The app will now automatically connect to the local Phi-4 server instead of OpenAI.

## API Endpoints

- `GET /health` - Server health check
- `GET /model/status` - Model loading status
- `POST /v1/chat/completions` - OpenAI-compatible chat endpoint

## Performance Notes

- **First run**: Model download and loading may take 5-10 minutes
- **GPU acceleration**: Automatically used if CUDA is available
- **CPU mode**: Will work but responses will be slower (10-30 seconds)
- **Memory**: Requires approximately 8GB RAM

## Troubleshooting

### Server Won't Start
- Check Python dependencies: `pip install -r requirements.txt`
- Verify sufficient disk space for model download (~8GB)
- Check available memory (minimum 8GB recommended)

### Slow Response Times
- Ensure GPU acceleration is working: Check server logs for CUDA status
- Consider using a smaller model if memory is limited
- Close other memory-intensive applications

### Connection Issues
- Verify server is running on port 8080
- Check firewall settings
- Ensure Flutter web app can access localhost:8080

## Japanese Language Support

The system prompt is configured in Japanese to provide appropriate responses for language learning:

```
あなたは親しみやすい日本語の先生です。学習者と自然な会話をしてください。
- 簡潔で分かりやすい日本語で応答してください
- 学習者のレベルに合わせて適切な語彙を使ってください
- 間違いがあっても優しく訂正してください
- 会話を続けるために質問をしてください
- 文化的な話題も交えて楽しい会話にしてください
```

The Phi-4 model should provide natural Japanese responses suitable for language learning conversations.