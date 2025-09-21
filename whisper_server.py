#!/usr/bin/env python3
"""
Local Whisper Server for Japanese Speech-to-Text
Runs OpenAI Whisper medium model locally for Japanese audio transcription
"""

import os
import tempfile
import logging
from flask import Flask, request, jsonify
from flask_cors import CORS
import whisper
import torch

# Configure logging
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

app = Flask(__name__)
CORS(app)  # Enable CORS for Flutter web app

# Load Whisper model
logger.info("Loading Whisper medium model...")
model = whisper.load_model("medium")
logger.info("Whisper model loaded successfully")

@app.route('/health', methods=['GET'])
def health_check():
    """Health check endpoint"""
    return jsonify({"status": "healthy", "model": "whisper-medium"})

@app.route('/transcribe', methods=['POST'])
def transcribe_audio():
    """
    Transcribe audio file to Japanese text
    Expects multipart/form-data with 'audio' file
    """
    try:
        if 'audio' not in request.files:
            return jsonify({"error": "No audio file provided"}), 400
        
        audio_file = request.files['audio']
        if audio_file.filename == '':
            return jsonify({"error": "No audio file selected"}), 400
        
        # Save uploaded file to temporary location
        with tempfile.NamedTemporaryFile(delete=False, suffix='.wav') as temp_file:
            audio_file.save(temp_file.name)
            temp_path = temp_file.name
        
        logger.info(f"Processing audio file: {temp_path}")
        
        # Transcribe with Whisper
        result = model.transcribe(
            temp_path,
            language='ja',  # Japanese language
            task='transcribe'  # Transcription (not translation)
        )
        
        # Clean up temporary file
        os.unlink(temp_path)
        
        # Extract transcribed text
        transcribed_text = result["text"].strip()
        
        logger.info(f"Transcription successful: {transcribed_text[:50]}...")
        
        return jsonify({
            "success": True,
            "text": transcribed_text,
            "language": "japanese",
            "segments": result.get("segments", [])
        })
        
    except Exception as e:
        logger.error(f"Transcription error: {str(e)}")
        return jsonify({"error": f"Transcription failed: {str(e)}"}), 500

@app.route('/translate', methods=['POST'])
def translate_audio():
    """
    Transcribe and translate audio file from Japanese to English
    Expects multipart/form-data with 'audio' file
    """
    try:
        if 'audio' not in request.files:
            return jsonify({"error": "No audio file provided"}), 400
        
        audio_file = request.files['audio']
        if audio_file.filename == '':
            return jsonify({"error": "No audio file selected"}), 400
        
        # Save uploaded file to temporary location
        with tempfile.NamedTemporaryFile(delete=False, suffix='.wav') as temp_file:
            audio_file.save(temp_file.name)
            temp_path = temp_file.name
        
        logger.info(f"Processing audio file for translation: {temp_path}")
        
        # Transcribe with Whisper (translate to English)
        result = model.transcribe(
            temp_path,
            language='ja',  # Source: Japanese
            task='translate'  # Translation to English
        )
        
        # Clean up temporary file
        os.unlink(temp_path)
        
        # Extract translated text
        translated_text = result["text"].strip()
        
        logger.info(f"Translation successful: {translated_text[:50]}...")
        
        return jsonify({
            "success": True,
            "original_language": "japanese",
            "translated_text": translated_text,
            "target_language": "english",
            "segments": result.get("segments", [])
        })
        
    except Exception as e:
        logger.error(f"Translation error: {str(e)}")
        return jsonify({"error": f"Translation failed: {str(e)}"}), 500

if __name__ == '__main__':
    # Check if CUDA is available
    if torch.cuda.is_available():
        logger.info(f"CUDA available: {torch.cuda.get_device_name(0)}")
    else:
        logger.info("Running on CPU")
    
    # Start Flask server
    logger.info("Starting Whisper server on http://localhost:5000")
    app.run(host='0.0.0.0', port=5000, debug=False)