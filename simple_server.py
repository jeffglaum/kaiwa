#!/usr/bin/env python3
"""
Simple local conversation server for kAIwa app - Fallback version
Uses basic transformers pipeline without advanced features
"""

import sys
import os
import logging
import time
from datetime import datetime

# Set up logging early
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

try:
    from flask import Flask, request, jsonify
    from flask_cors import CORS
    logger.info("Flask libraries imported successfully")
except ImportError as e:
    logger.error(f"Failed to import Flask: {e}")
    logger.error("Please install Flask: pip install flask flask-cors")
    sys.exit(1)

try:
    import torch
    from transformers import AutoTokenizer, AutoModelForCausalLM, pipeline
    logger.info("Core libraries imported successfully")
except ImportError as e:
    logger.error(f"Failed to import required libraries: {e}")
    sys.exit(1)

import json

app = Flask(__name__)
CORS(app)

# Global variables
model = None
tokenizer = None
pipe = None
current_model_name = None

# Simple generation parameters
generation_args = {
    "max_new_tokens": 150,
    "do_sample": True,
    "temperature": 0.7,
    "top_p": 0.9,
    "pad_token_id": None,
}

def load_simple_model():
    """Load a simple, reliable model for conversation"""
    global model, tokenizer, pipe, generation_args, current_model_name
    
    # List of reliable models to try
    models_to_try = [
        "microsoft/DialoGPT-medium",
        "microsoft/DialoGPT-small",
        "gpt2",
    ]
    
    for model_name in models_to_try:
        logger.info(f"Attempting to load {model_name}...")
        try:
            tokenizer = AutoTokenizer.from_pretrained(model_name)
            model = AutoModelForCausalLM.from_pretrained(model_name)
            
            # Set pad token
            if tokenizer.pad_token is None:
                tokenizer.pad_token = tokenizer.eos_token
            
            generation_args["pad_token_id"] = tokenizer.pad_token_id
            
            pipe = pipeline(
                "text-generation",
                model=model,
                tokenizer=tokenizer,
                device=0 if torch.cuda.is_available() else -1
            )
            
            current_model_name = model_name
            logger.info(f"Successfully loaded {model_name}")
            return True
            
        except Exception as e:
            logger.warning(f"Failed to load {model_name}: {e}")
            continue
    
    logger.error("Failed to load any model")
    return False

def generate_simple_response(messages):
    """Generate response using simple approach"""
    try:
        # Extract the last user message
        user_message = ""
        for msg in reversed(messages):
            if msg.get("role") == "user":
                user_message = msg.get("content", "")
                break
        
        if not user_message:
            return "申し訳ありませんが、メッセージが見つかりません。"
        
        # For DialoGPT, we use a simpler approach
        if "DialoGPT" in current_model_name:
            # Encode the user message
            inputs = tokenizer.encode(user_message + tokenizer.eos_token, return_tensors="pt")
            
            # Generate response
            with torch.no_grad():
                outputs = model.generate(
                    inputs,
                    max_length=inputs.shape[1] + 100,
                    num_beams=5,
                    no_repeat_ngram_size=2,
                    temperature=0.7,
                    do_sample=True,
                    early_stopping=True,
                    pad_token_id=tokenizer.pad_token_id,
                    eos_token_id=tokenizer.eos_token_id
                )
            
            # Decode response
            response = tokenizer.decode(outputs[0][inputs.shape[1]:], skip_special_tokens=True)
            
        else:
            # For other models, use pipeline
            prompt = f"User: {user_message}\nAssistant:"
            outputs = pipe(prompt, **generation_args)
            response = outputs[0]['generated_text'][len(prompt):].strip()
        
        # Clean up the response
        response = response.strip()
        if not response:
            response = "そうですね。もう少し詳しく教えてください。"
            
        logger.info(f"Generated response: {response}")
        return response
        
    except Exception as e:
        logger.error(f"Error generating response: {e}")
        return "申し訳ありませんが、応答を生成できませんでした。"

@app.route('/v1/chat/completions', methods=['POST'])
def chat_completions():
    """Simple chat completions endpoint"""
    try:
        if pipe is None:
            return jsonify({
                "error": {
                    "message": "Model not loaded",
                    "type": "model_error",
                    "code": "model_not_loaded"
                }
            }), 500
        
        data = request.get_json()
        if not data or 'messages' not in data:
            return jsonify({
                "error": {
                    "message": "No messages provided",
                    "type": "invalid_request_error"
                }
            }), 400
        
        messages = data['messages']
        logger.info(f"Processing {len(messages)} messages")
        
        # Generate response
        response_text = generate_simple_response(messages)
        
        # Return OpenAI-compatible response
        return jsonify({
            "id": f"chatcmpl-simple-{int(time.time())}",
            "object": "chat.completion",
            "created": int(time.time()),
            "model": current_model_name,
            "choices": [{
                "index": 0,
                "message": {
                    "role": "assistant",
                    "content": response_text
                },
                "finish_reason": "stop"
            }]
        })
        
    except Exception as e:
        logger.error(f"Error in chat_completions: {e}")
        return jsonify({
            "error": {
                "message": str(e),
                "type": "internal_error"
            }
        }), 500

@app.route('/health', methods=['GET'])
def health_check():
    """Health check endpoint"""
    return jsonify({
        "status": "healthy" if pipe is not None else "model_not_loaded",
        "model": current_model_name,
        "timestamp": datetime.now().isoformat()
    })

@app.route('/model/status', methods=['GET'])
def model_status():
    """Model status endpoint"""
    return jsonify({
        "model_loaded": pipe is not None,
        "model_name": current_model_name,
        "device": "cuda" if torch.cuda.is_available() else "cpu",
        "timestamp": datetime.now().isoformat()
    })

if __name__ == '__main__':
    logger.info("Starting simple conversation server...")
    
    if load_simple_model():
        logger.info("Starting Flask server on http://localhost:8080")
        app.run(host='0.0.0.0', port=8080, debug=False, threaded=True)
    else:
        logger.error("Failed to load any model. Exiting.")
        sys.exit(1)