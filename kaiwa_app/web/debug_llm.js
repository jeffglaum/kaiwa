// Debug helper for LLM service (local Phi-4 server)

// fetch() has no timeout option, so abort via AbortController instead
async function fetchWithTimeout(url, options = {}, timeoutMs = 5000) {
    const controller = new AbortController();
    const timer = setTimeout(() => controller.abort(), timeoutMs);
    try {
        return await fetch(url, { ...options, signal: controller.signal });
    } finally {
        clearTimeout(timer);
    }
}

window.debugLLM = async function() {
    console.log('=== LLM Debug Information ===');

    // Check if LLM service exists
    const service = window.llmService;
    console.log('1. LLM Service exists:', !!service);
    console.log('2. getLLMResponse function exists:', !!window.getLLMResponse);
    if (!service) {
        console.log('   ❌ llm_service.js not loaded; stopping');
        console.log('=== End Debug ===');
        return;
    }

    // Show server configuration
    console.log('3. Server configuration:');
    console.log('   Chat URL:  ', service.baseUrl);
    console.log('   Health URL:', service.healthUrl);
    console.log('   Model:     ', service.model);

    // Test connectivity to the local server
    console.log('4. Testing local server connectivity...');
    try {
        const response = await fetchWithTimeout(service.healthUrl);
        console.log('   Health response status:', response.status);
        if (response.ok) {
            const health = await response.json();
            const icon = health.status === 'healthy' ? '✅' : '⚠️';
            console.log(`   ${icon} Server status: ${health.status} (model: ${health.model})`);
        } else {
            console.log('   ❌ Health check error:', await response.text());
        }
    } catch (error) {
        const reason = error.name === 'AbortError' ? 'timed out after 5s' : error.message;
        console.log('   ❌ Server not reachable:', reason);
        console.log('   Start it with ./start_phi4_server.sh');
    }

    // Test LLM service directly
    console.log('5. Testing LLM service...');
    try {
        const testResponse = await service.getTeacherResponse('テスト');
        console.log('   ✅ LLM service response:', testResponse);
    } catch (error) {
        console.log('   ❌ LLM service error:', error);
    }

    console.log('=== End Debug ===');
};

console.log('Debug helper loaded. Run: window.debugLLM()');
