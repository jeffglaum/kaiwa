// Debug helper for LLM service
window.debugLLM = async function() {
    console.log('=== LLM Debug Information ===');
    
    // Check if LLM service exists
    console.log('1. LLM Service exists:', !!window.llmService);
    console.log('2. getLLMResponse function exists:', !!window.getLLMResponse);
    
    // Check API key
    console.log('3. API Key configured:', !!llmService.apiKey);
    if (llmService.apiKey) {
        console.log('   API Key length:', llmService.apiKey.length);
        console.log('   API Key format valid:', llmService.apiKey.startsWith('sk-'));
    }
    
    // Test simple fetch to OpenAI
    console.log('4. Testing OpenAI API connectivity...');
    try {
        const response = await fetch('https://api.openai.com/v1/models', {
            method: 'GET',
            headers: {
                'Authorization': `Bearer ${llmService.apiKey}`
            }
        });
        console.log('   OpenAI API response status:', response.status);
        if (response.ok) {
            console.log('   ✅ API connectivity working');
        } else {
            const errorText = await response.text();
            console.log('   ❌ API error:', errorText);
        }
    } catch (error) {
        console.log('   ❌ Network error:', error.message);
    }
    
    // Test LLM service directly
    console.log('5. Testing LLM service...');
    try {
        const testResponse = await llmService.getTeacherResponse('テスト');
        console.log('   ✅ LLM service response:', testResponse);
    } catch (error) {
        console.log('   ❌ LLM service error:', error);
    }
    
    console.log('=== End Debug ===');
};

console.log('Debug helper loaded. Run: window.debugLLM()');