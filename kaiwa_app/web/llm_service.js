// LLM Service for conversational responses
class LLMService {
    constructor() {
        this.apiKey = "";
        this.baseUrl = 'https://api.openai.com/v1/chat/completions';
        this.model = 'gpt-3.5-turbo';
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

    // Get teacher response from LLM
    async getTeacherResponse(studentMessage) {
        console.log('LLM Service: Getting response for message:', studentMessage);
        
        if (!this.apiKey) {
            console.error('LLM Service: No API key set');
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

            console.log('LLM Service: Making API request to:', this.baseUrl);
            const response = await fetch(this.baseUrl, {
                method: 'POST',
                headers: {
                    'Content-Type': 'application/json',
                    'Authorization': `Bearer ${this.apiKey}`
                },
                body: JSON.stringify({
                    model: this.model,
                    messages: messages,
                    max_tokens: 150,
                    temperature: 0.7,
                    presence_penalty: 0.1,
                    frequency_penalty: 0.1
                })
            });

            console.log('LLM Service: Response status:', response.status, response.statusText);

            if (!response.ok) {
                const errorText = await response.text();
                console.error('LLM Service: API error response:', errorText);
                throw new Error(`LLM API error: ${response.status} ${response.statusText} - ${errorText}`);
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
            hasApiKey: !!this.apiKey,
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

// Test API key function
window.testApiKey = function() {
    console.log('API Key configured:', !!llmService.apiKey);
    console.log('API Key length:', llmService.apiKey ? llmService.apiKey.length : 0);
    console.log('API Key starts with sk-:', llmService.apiKey ? llmService.apiKey.startsWith('sk-') : false);
    return llmService.apiKey ? 'API Key configured' : 'No API Key';
};

console.log('LLM Service initialized');
console.log('API Key configured:', !!llmService.apiKey);
console.log('To test: window.testLLM("テストメッセージ")');
console.log('To check API key: window.testApiKey()');