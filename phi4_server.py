#!/usr/bin/env python3
"""
Local Phi-4 model server for kAIwa app
Provides an OpenAI-compatible API endpoint using Microsoft Phi-4-mini-instruct model
"""

import sys
import os
import torch
import logging
import time
from datetime import datetime

# Set up logging early
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

try:
    from transformers import AutoModelForCausalLM, AutoTokenizer, pipeline
    logger.info("Transformers library imported successfully")
except ImportError as e:
    logger.error(f"Failed to import transformers: {e}")
    logger.error("Please upgrade transformers: pip install --upgrade transformers>=4.47.0")
    sys.exit(1)

try:
    from flask import Flask, request, jsonify
    from flask_cors import CORS
    logger.info("Flask libraries imported successfully")
except ImportError as e:
    logger.error(f"Failed to import Flask: {e}")
    logger.error("Please install Flask: pip install flask flask-cors")
    sys.exit(1)

import json

# Logging already set up above

app = Flask(__name__)
CORS(app)  # Enable CORS for web requests

# Global variables for model and pipeline
model = None
tokenizer = None
pipe = None

# Generation parameters optimized for Japanese conversation
generation_args = {
    "max_new_tokens": 150,  # Match the original max_tokens from OpenAI call
    "return_full_text": False,
    "do_sample": True,
    "temperature": 0.7,
    "top_p": 0.9,
    "repetition_penalty": 1.1,  # Reduce repetition
    "pad_token_id": None,  # Will be set after tokenizer is loaded
}

def load_model():
    """Load the Phi-4 model and tokenizer with fallback options"""
    global model, tokenizer, pipe, generation_args
    
    # Check transformers version
    import transformers
    logger.info(f"Transformers version: {transformers.__version__}")
    
    # List of models to try in order of preference
    model_options = [
        "microsoft/Phi-4-mini-instruct",
        #"microsoft/Phi-3.5-mini-instruct", 
        #"microsoft/Phi-3-mini-4k-instruct",
        #"microsoft/DialoGPT-medium"
    ]
    
    torch.random.manual_seed(0)
    
    for model_path in model_options:
        logger.info(f"Attempting to load model: {model_path}")
        try:
            # Try loading the model
            model = AutoModelForCausalLM.from_pretrained(
                model_path,
                device_map="auto",
                torch_dtype="auto",
                trust_remote_code=True,
                use_safetensors=True,
            )
            tokenizer = AutoTokenizer.from_pretrained(model_path, trust_remote_code=True)
            
            # Set pad_token_id if not already set
            if tokenizer.pad_token is None:
                tokenizer.pad_token = tokenizer.eos_token
            generation_args["pad_token_id"] = tokenizer.pad_token_id
            
            pipe = pipeline(
                "text-generation",
                model=model,
                tokenizer=tokenizer,
            )
            
            logger.info(f"Successfully loaded model: {model_path}")
            return True
            
        except Exception as e:
            logger.warning(f"Failed to load {model_path}: {e}")
            # Clean up any partially loaded model
            if 'model' in globals() and model is not None:
                del model
            if 'tokenizer' in globals() and tokenizer is not None:
                del tokenizer
            if 'pipe' in globals() and pipe is not None:
                del pipe
            continue
    
    logger.error("Failed to load any compatible model")
    return False

def generate_response(messages):
    """Generate a response using the Phi-4 model"""
    try:
        # Ensure messages are in the correct format
        formatted_messages = []
        for msg in messages:
            if isinstance(msg, dict) and 'role' in msg and 'content' in msg:
                formatted_messages.append({
                    "role": msg["role"],
                    "content": msg["content"]
                })
        
        if not formatted_messages:
            raise ValueError("No valid messages provided")
        
        logger.info(f"Generating response for {len(formatted_messages)} messages")
        logger.debug(f"Messages: {formatted_messages}")
        
        # Generate response using the pipeline
        output = pipe(formatted_messages, **generation_args)
        
        if not output or not output[0] or 'generated_text' not in output[0]:
            raise ValueError("Invalid output from model")
        
        response_text = output[0]['generated_text'].strip()
        logger.info(f"Generated response: {response_text}")
        
        return response_text
        
    except Exception as e:
        logger.error(f"Error generating response: {e}")
        raise

@app.route('/v1/chat/completions', methods=['POST'])
def chat_completions():
    """OpenAI-compatible chat completions endpoint"""
    try:
        # Check if model is loaded
        if pipe is None:
            return jsonify({
                "error": {
                    "message": "Model not loaded",
                    "type": "model_error",
                    "code": "model_not_loaded"
                }
            }), 500
        
        # Parse request
        data = request.get_json()
        if not data:
            return jsonify({
                "error": {
                    "message": "No JSON data provided",
                    "type": "invalid_request_error",
                    "code": "invalid_json"
                }
            }), 400
        
        # Extract messages
        messages = data.get('messages', [])
        if not messages:
            return jsonify({
                "error": {
                    "message": "No messages provided",
                    "type": "invalid_request_error",
                    "code": "no_messages"
                }
            }), 400
        
        # Extract parameters (use provided values or defaults)
        temperature = data.get('temperature', 0.7)
        max_tokens = data.get('max_tokens', 150)
        
        # Update generation parameters
        current_generation_args = generation_args.copy()
        current_generation_args['temperature'] = temperature
        current_generation_args['max_new_tokens'] = max_tokens
        
        logger.info(f"Processing chat completion request with {len(messages)} messages")
        
        # Generate response
        start_time = time.time()
        response_text = generate_response(messages)
        generation_time = time.time() - start_time
        
        # Create OpenAI-compatible response
        response = {
            "id": f"chatcmpl-phi4-{int(time.time())}",
            "object": "chat.completion",
            "created": int(time.time()),
            "model": "phi-4-mini-instruct",
            "choices": [{
                "index": 0,
                "message": {
                    "role": "assistant",
                    "content": response_text
                },
                "finish_reason": "stop"
            }],
            "usage": {
                "prompt_tokens": -1,  # Not calculated for simplicity
                "completion_tokens": -1,
                "total_tokens": -1
            }
        }
        
        logger.info(f"Response generated in {generation_time:.2f}s")
        return jsonify(response)
        
    except Exception as e:
        logger.error(f"Error in chat_completions endpoint: {e}")
        return jsonify({
            "error": {
                "message": str(e),
                "type": "internal_error",
                "code": "generation_failed"
            }
        }), 500

@app.route('/health', methods=['GET'])
def health_check():
    """Health check endpoint"""
    return jsonify({
        "status": "healthy" if pipe is not None else "model_not_loaded",
        "model": "phi-4-mini-instruct",
        "timestamp": datetime.now().isoformat()
    })

@app.route('/model/status', methods=['GET'])
def model_status():
    """Model status endpoint"""
    return jsonify({
        "model_loaded": pipe is not None,
        "model_path": "microsoft/Phi-4-mini-instruct",
        "device": str(next(model.parameters()).device) if model is not None else None,
        "timestamp": datetime.now().isoformat()
    })

if __name__ == '__main__':
    logger.info("Starting Phi-4 model server...")
    
    # Load the model
    if load_model():
        logger.info("Starting Flask server on http://localhost:8080")
        app.run(host='0.0.0.0', port=8080, debug=False, threaded=True)
    else:
        logger.error("Failed to load model. Exiting.")
        exit(1)