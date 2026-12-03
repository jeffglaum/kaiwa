#!/usr/bin/env python3
"""
Test script for the local Phi-4 server
"""

import requests
import json
import time

def test_server():
    base_url = "http://localhost:8080"
    
    print("Testing local Phi-4 server...")
    
    # Test health endpoint
    try:
        response = requests.get(f"{base_url}/health", timeout=5)
        if response.status_code == 200:
            health_data = response.json()
            print(f"✓ Health check: {health_data['status']}")
        else:
            print(f"✗ Health check failed: {response.status_code}")
            return False
    except Exception as e:
        print(f"✗ Health check failed: {e}")
        return False
    
    # Test model status
    try:
        response = requests.get(f"{base_url}/model/status", timeout=5)
        if response.status_code == 200:
            status_data = response.json()
            print(f"✓ Model loaded: {status_data['model_loaded']}")
        else:
            print(f"✗ Model status check failed: {response.status_code}")
    except Exception as e:
        print(f"✗ Model status check failed: {e}")
    
    # Test chat completion
    test_messages = [
        {
            "role": "system", 
            "content": "あなたは親しみやすい日本語の先生です。簡潔で分かりやすい日本語で応答してください。"
        },
        {
            "role": "user", 
            "content": "こんにちは！元気ですか？"
        }
    ]
    
    try:
        print("\nTesting chat completion...")
        start_time = time.time()
        
        response = requests.post(
            f"{base_url}/v1/chat/completions",
            headers={"Content-Type": "application/json"},
            json={
                "model": "phi-4-mini-instruct",
                "messages": test_messages,
                "max_tokens": 150,
                "temperature": 0.7
            },
            timeout=60  # Give it time to generate
        )
        
        end_time = time.time()
        
        if response.status_code == 200:
            data = response.json()
            if 'choices' in data and data['choices']:
                response_text = data['choices'][0]['message']['content']
                print(f"✓ Chat completion successful ({end_time - start_time:.2f}s)")
                print(f"Response: {response_text}")
                return True
            else:
                print(f"✗ Invalid response format: {data}")
                return False
        else:
            print(f"✗ Chat completion failed: {response.status_code}")
            print(f"Response: {response.text}")
            return False
            
    except Exception as e:
        print(f"✗ Chat completion failed: {e}")
        return False

if __name__ == "__main__":
    success = test_server()
    if success:
        print("\n✓ All tests passed! The Phi-4 server is working correctly.")
    else:
        print("\n✗ Some tests failed. Check the server logs for details.")