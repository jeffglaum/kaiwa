import torch
from transformers import AutoModelForCausalLM, AutoTokenizer, pipeline
import sys
 
torch.random.manual_seed(0)

print("Loading Phi-4 model... This may take a moment.")
model_path = "microsoft/Phi-4-mini-instruct"
model = AutoModelForCausalLM.from_pretrained(
    model_path,
    device_map="auto",
    torch_dtype="auto",
    trust_remote_code=True,
)
tokenizer = AutoTokenizer.from_pretrained(model_path)
print("Model loaded successfully!\n")
 
# Initialize conversation with system message and some example context
messages = [
    {"role": "system", "content": "You are a friendly conversational partner. You engage in chat as an equal, expressing opinions, curiosity, humor, and emotions, and you do not prioritize giving advice or solving problems. Treat the conversation as a casual exchange between peers."},
    #{"role": "user", "content": "I'm planning to catch up on reading this weekend."},
    #{"role": "assistant", "content": "That sounds like a great way to relax! Do you have a favorite book or genre you're excited to dive into?"},
    #{"role": "user", "content": "I like reading science fiction books."},
    #{"role": "assistant", "content": "Nice choice! Sci-fi is such a great escape. Are you more into the hard science stuff with lots of technical details, or do you prefer the more adventure and world-building focused stories? I'm always curious what draws people to different types of sci-fi."},
]
 
pipe = pipeline(
    "text-generation",
    model=model,
    tokenizer=tokenizer,
)
 
generation_args = {
    "max_new_tokens": 500,
    "return_full_text": False,
    "do_sample": True,
    "temperature": 0.7,
    "top_p": 0.9,
}

def print_chat_history():
    """Print the current chat history in a readable format"""
    print("\n" + "="*60)
    print("CHAT HISTORY")
    print("="*60)
    for msg in messages[1:]:  # Skip system message
        role = msg["role"].upper()
        content = msg["content"]
        if role == "USER":
            print(f"YOU: {content}")
        else:
            print(f"PHI-4: {content}")
        print()

def chat_loop():
    """Main chat loop"""
    print("="*60)
    print("Type 'quit', 'exit', or press Ctrl+C to end the conversation")
    print("Type 'history' to see the full conversation history")
    print("="*60 + "\n")
    
    # Show initial context
    print("What would you like to talk about?\n")
    
    try:
        while True:
            # Get user input
            user_input = input("YOU: ").strip()
            
            # Check for exit commands
            if user_input.lower() in ['quit', 'exit', 'q']:
                print("\nThanks for chatting! Goodbye! 👋")
                break
            
            # Check for history command
            if user_input.lower() == 'history':
                print_chat_history()
                continue
            
            # Skip empty inputs
            if not user_input:
                print("Please enter a message or type 'quit' to exit.")
                continue
            
            # Add user message to conversation
            messages.append({"role": "user", "content": user_input})
            
            # Generate AI response
            print("PHI-4: ", end="", flush=True)
            try:
                output = pipe(messages, **generation_args)
                ai_response = output[0]['generated_text'].strip()
                print(ai_response)
                
                # Add AI response to conversation history
                messages.append({"role": "assistant", "content": ai_response})
                
            except Exception as e:
                print(f"Sorry, I encountered an error generating a response: {e}")
                # Remove the user message if we couldn't generate a response
                messages.pop()
            
            print()  # Add a blank line for readability
            
    except KeyboardInterrupt:
        print("\n\nChat interrupted. Thanks for chatting! Goodbye! 👋")
    except Exception as e:
        print(f"\nAn unexpected error occurred: {e}")
        print("Thanks for chatting! Goodbye! 👋")

if __name__ == "__main__":
    chat_loop()

