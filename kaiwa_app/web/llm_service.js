// LLM Service for conversational responses using local Phi-4 model
class LLMService {
    constructor() {
        // Local Phi-4 server configuration
        this.baseUrl = 'http://localhost:8080/v1/chat/completions';
        this.healthUrl = 'http://localhost:8080/health';
        this.model = 'phi-4-mini-instruct';
        this.conversationHistory = [];
        this.systemPrompt = `あなたは親しみやすい日本語の先生です。学習者と自然な会話をしてください。
- 簡潔で分かりやすい日本語で応答してください
- 学習者のレベルに合わせて適切な語彙を使ってください
- 間違いがあっても優しく訂正してください
- 会話を続けるために質問をしてください
- 文化的な話題も交えて楽しい会話にしてください

学習者の発言に対して、自然で教育的な応答をしてください。`;
    }

    // Set custom system prompt
    setSystemPrompt(prompt) {
        this.systemPrompt = prompt;
        console.log('System prompt updated');
    }

    // Add a message to conversation history
    addToHistory(role, content) {
        this.conversationHistory.push({ role, content });
        
        // Keep only last 10 messages to avoid token limits
        if (this.conversationHistory.length > 10) {
            this.conversationHistory = this.conversationHistory.slice(-10);
        }
    }

    // Clear conversation history
    clearHistory() {
        this.conversationHistory = [];
        console.log('Conversation history cleared');
    }

    // Check if local Phi-4 server is available
    async checkServerHealth() {
        try {
            const response = await fetch(this.healthUrl, {
                method: 'GET',
                timeout: 5000
            });
            return response.ok;
        } catch (error) {
            console.warn('LLM Service: Local server health check failed:', error);
            return false;
        }
    }

    // Get teacher response from local Phi-4 model
    async getTeacherResponse(studentMessage) {
        console.log('LLM Service: Getting response for message:', studentMessage);
        
        // Check if local server is available
        const serverAvailable = await this.checkServerHealth();
        if (!serverAvailable) {
            console.warn('LLM Service: Local Phi-4 server not available, using fallback');
            return this.getFallbackResponse(studentMessage);
        }

        try {
            // Add student message to history
            this.addToHistory('user', studentMessage);
            console.log('LLM Service: Added to history, current length:', this.conversationHistory.length);

            // Prepare messages for API
            const messages = [
                { role: 'system', content: this.systemPrompt },
                ...this.conversationHistory
            ];
            console.log('LLM Service: Prepared messages:', messages);

            console.log('LLM Service: Making API request to local Phi-4 server:', this.baseUrl);
            const response = await fetch(this.baseUrl, {
                method: 'POST',
                headers: {
                    'Content-Type': 'application/json'
                    // No authorization header needed for local server
                },
                body: JSON.stringify({
                    model: this.model,
                    messages: messages,
                    max_tokens: 150,
                    temperature: 0.7
                })
            });

            console.log('LLM Service: Response status:', response.status, response.statusText);

            if (!response.ok) {
                const errorText = await response.text();
                console.error('LLM Service: Local server error response:', errorText);
                throw new Error(`Local Phi-4 server error: ${response.status} ${response.statusText} - ${errorText}`);
            }

            const data = await response.json();
            console.log('LLM Service: API response data:', data);
            
            if (!data.choices || !data.choices[0] || !data.choices[0].message) {
                throw new Error('Invalid response structure from API');
            }
            
            const teacherResponse = data.choices[0].message.content.trim();

            // Add teacher response to history
            this.addToHistory('assistant', teacherResponse);

            console.log('LLM Service: Successful response:', teacherResponse);
            return teacherResponse;

        } catch (error) {
            console.error('LLM Service: Error getting response:', error);
            console.error('LLM Service: Error stack:', error.stack);
            return this.getFallbackResponse(studentMessage);
        }
    }

    // Fallback responses when LLM is not available
    getFallbackResponse(studentMessage) {
        const fallbackResponses = [
            "そうですね！もう少し詳しく教えてください。",
            "なるほど、面白いですね。他に何かありますか？",
            "いいですね！続けてください。",
            "ありがとうございます。もっと聞かせてください。",
            "そうですか。どう思いますか？",
            "素晴らしいですね！他にも何かありますか？",
            "とても興味深いです。もう少し説明してもらえますか？",
            "はい、分かりました。続けてお話しください。"
        ];

        // Simple response based on input
        if (studentMessage.includes('こんにちは') || studentMessage.includes('おはよう')) {
            return "こんにちは！調子はどうですか？";
        }
        if (studentMessage.includes('ありがとう')) {
            return "どういたしまして！他に何かお手伝いできることはありますか？";
        }
        if (studentMessage.includes('さようなら') || studentMessage.includes('また')) {
            return "はい、また今度お話ししましょう！";
        }

        // Random fallback response
        const randomIndex = Math.floor(Math.random() * fallbackResponses.length);
        return fallbackResponses[randomIndex];
    }

    // Get conversation summary for debugging
    getConversationSummary() {
        return {
            historyLength: this.conversationHistory.length,
            serverUrl: this.baseUrl,
            healthUrl: this.healthUrl,
            model: this.model,
            history: this.conversationHistory
        };
    }
}

// Create global LLM service instance
const llmService = new LLMService();

// Make service available globally
window.llmService = llmService;

// Helper functions for easy access
window.getLLMResponse = (message) => llmService.getTeacherResponse(message);
window.clearLLMHistory = () => llmService.clearHistory();
window.getLLMSummary = () => llmService.getConversationSummary();

// Test function
window.testLLM = async function(message = "こんにちは") {
    console.log('Testing LLM with message:', message);
    try {
        const response = await llmService.getTeacherResponse(message);
        console.log('LLM test response:', response);
        return response;
    } catch (error) {
        console.error('LLM test error:', error);
        return null;
    }
};

// Test server connection function
window.testServerConnection = async function() {
    try {
        const isHealthy = await llmService.checkServerHealth();
        console.log('Local Phi-4 server available:', isHealthy);
        return isHealthy ? 'Server is running' : 'Server not available';
    } catch (error) {
        console.error('Server connection test failed:', error);
        return 'Connection failed';
    }
};

console.log('LLM Service initialized with local Phi-4 server');
console.log('Server URL:', llmService.baseUrl);
console.log('To test: window.testLLM("テストメッセージ")');
console.log('To check server: window.testServerConnection()');