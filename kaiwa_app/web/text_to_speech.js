// Text-to-Speech functionality for kAIwa app - Japanese only
let isSpeaking = false;
let currentUtterance = null;

// Available Japanese voices (will be populated when voices are loaded)
let japaneseVoices = [];

// Voice preferences - both teacher and student use Japanese voices
let selectedJapaneseFemaleVoice = null; // Teacher voice
let selectedJapaneseMaleVoice = null;   // Student voice

// Initialize voices when they become available
function initializeVoices() {
    return new Promise((resolve) => {
        const loadVoices = () => {
            const voices = speechSynthesis.getVoices();
            
            // Filter Japanese voices only
            japaneseVoices = voices.filter(voice => 
                voice.lang.startsWith('ja') || 
                voice.name.toLowerCase().includes('japanese')
            );
            
            // Select preferred voices
            selectPreferredVoices();
            
            console.log('Available Japanese voices:', japaneseVoices.map(v => `${v.name} (${v.gender || 'unknown'})`));
            console.log('Selected teacher voice (female):', selectedJapaneseFemaleVoice?.name);
            console.log('Selected student voice (male):', selectedJapaneseMaleVoice?.name);
            
            resolve();
        };
        
        // Load voices immediately if available
        if (speechSynthesis.getVoices().length > 0) {
            loadVoices();
        } else {
            // Wait for voices to load
            speechSynthesis.addEventListener('voiceschanged', loadVoices, { once: true });
        }
    });
}

function selectPreferredVoices() {
    console.log('=== JAPANESE VOICE SELECTION ===');
    console.log('Available Japanese voices:', japaneseVoices.length);
    
    // Log all Japanese voices for debugging
    japaneseVoices.forEach((voice, index) => {
        console.log(`Japanese voice ${index}:`, voice.name, voice.lang, voice.gender || 'unknown');
    });
    
    // Select Japanese female voice for teacher (prefer female names or specific voices)
    selectedJapaneseFemaleVoice = japaneseVoices.find(voice => 
        voice.name.toLowerCase().includes('female') ||
        voice.name.toLowerCase().includes('kyoko') ||
        voice.name.toLowerCase().includes('otoya') ||
        voice.name.toLowerCase().includes('haruka') ||
        voice.name.toLowerCase().includes('nanako') ||
        voice.name.toLowerCase().includes('sayaka')
    ) || japaneseVoices.find(voice => voice.gender === 'female') || japaneseVoices[0];
    
    // Select Japanese male voice for student (prefer male names or specific voices)
    selectedJapaneseMaleVoice = japaneseVoices.find(voice => {
        const name = voice.name.toLowerCase();
        return name.includes('male') ||
               name.includes('ichiro') ||
               name.includes('jiro') ||
               name.includes('taro') ||
               name.includes('hideo') ||
               name.includes('takeshi') ||
               name.includes('hiroshi') ||
               name.includes('kenji') ||
               name.includes('satoshi');
    });
    
    // If no male name found, try by gender property
    if (!selectedJapaneseMaleVoice) {
        selectedJapaneseMaleVoice = japaneseVoices.find(voice => voice.gender === 'male');
        console.log('Selected Japanese male by gender:', selectedJapaneseMaleVoice?.name);
    }
    
    // If still no male voice, use a different female voice or any available Japanese voice
    if (!selectedJapaneseMaleVoice && japaneseVoices.length > 1) {
        // Try to find a second voice that's different from the female voice
        selectedJapaneseMaleVoice = japaneseVoices.find(voice => voice !== selectedJapaneseFemaleVoice);
        console.log('Using different Japanese voice for male student:', selectedJapaneseMaleVoice?.name);
    }
    
    // Final fallback: use any available Japanese voice
    if (!selectedJapaneseMaleVoice && japaneseVoices.length > 0) {
        selectedJapaneseMaleVoice = japaneseVoices[0];
        console.log('Using fallback Japanese voice for student:', selectedJapaneseMaleVoice?.name);
    }
    
    console.log('Voice selection complete:');
    console.log('Teacher voice (female):', selectedJapaneseFemaleVoice ? selectedJapaneseFemaleVoice.name : 'None');
    console.log('Student voice (male):', selectedJapaneseMaleVoice ? selectedJapaneseMaleVoice.name : 'None');
    console.log('Total Japanese voices:', japaneseVoices.length);
    console.log('=== END VOICE SELECTION ===');
}

// Speak text with specified voice type
function speakText(text, voiceType = 'japanese-female', rate = 1.0, pitch = 1.0) {
    return new Promise((resolve, reject) => {
        // Stop any current speech
        stopSpeaking();
        
        if (!text || text.trim() === '') {
            resolve();
            return;
        }
        
        const utterance = new SpeechSynthesisUtterance(text);
        
        // Select voice based on type - all Japanese
        switch (voiceType) {
            case 'japanese-female':
                if (selectedJapaneseFemaleVoice) {
                    utterance.voice = selectedJapaneseFemaleVoice;
                    utterance.lang = 'ja-JP';
                    utterance.rate = rate * 1.1; // Teacher speaks a bit faster
                    utterance.pitch = pitch * 1.2; // Slightly higher pitch for female
                    console.log('Using Japanese female voice (teacher):', selectedJapaneseFemaleVoice.name, 'rate:', utterance.rate);
                }
                break;
            case 'japanese-male':
                console.log('=== JAPANESE MALE TTS DEBUG ===');
                console.log('selectedJapaneseMaleVoice:', selectedJapaneseMaleVoice);
                if (selectedJapaneseMaleVoice) {
                    utterance.voice = selectedJapaneseMaleVoice;
                    utterance.lang = 'ja-JP';
                    utterance.rate = rate;
                    utterance.pitch = pitch * 0.9; // Slightly lower pitch for male
                    console.log('Using Japanese male voice (student):', selectedJapaneseMaleVoice.name, 'rate:', utterance.rate);
                    console.log('Voice details:', {
                        name: selectedJapaneseMaleVoice.name,
                        lang: selectedJapaneseMaleVoice.lang,
                        gender: selectedJapaneseMaleVoice.gender,
                        localService: selectedJapaneseMaleVoice.localService
                    });
                } else {
                    console.error('No Japanese male voice available!');
                    console.log('Available Japanese voices:', japaneseVoices.map(v => v.name));
                    
                    // Fallback to female voice if no male available
                    if (selectedJapaneseFemaleVoice) {
                        utterance.voice = selectedJapaneseFemaleVoice;
                        utterance.lang = 'ja-JP';
                        utterance.rate = rate;
                        utterance.pitch = pitch * 0.9; // Lower pitch to differentiate
                        console.log('Using Japanese female voice as fallback for student:', utterance.voice.name);
                    }
                }
                console.log('=== END JAPANESE MALE TTS DEBUG ===');
                break;
            default:
                // Default to Japanese female voice
                if (selectedJapaneseFemaleVoice) {
                    utterance.voice = selectedJapaneseFemaleVoice;
                    utterance.lang = 'ja-JP';
                    utterance.rate = rate * 1.1;
                    utterance.pitch = pitch * 1.2;
                    console.log('Auto-selected Japanese female voice for:', text.substring(0, 20));
                }
        }
        
        // Fallback if no voice was selected - use any Japanese voice
        if (!utterance.voice && japaneseVoices.length > 0) {
            utterance.voice = japaneseVoices[0];
            utterance.lang = 'ja-JP';
            console.log('Using fallback Japanese voice:', utterance.voice.name);
        }
        
        // Final fallback - use any available voice
        if (!utterance.voice && speechSynthesis.getVoices().length > 0) {
            utterance.voice = speechSynthesis.getVoices()[0];
            utterance.lang = 'ja-JP';
            console.log('Using emergency fallback voice:', utterance.voice.name);
        }
        
        // Additional check - if still no voice, log error
        if (!utterance.voice) {
            console.error('CRITICAL: No voice available for TTS!');
            console.log('Available voices:', speechSynthesis.getVoices().length);
            reject(new Error('No voice available'));
            return;
        }
        
        console.log('About to speak with voice:', utterance.voice.name, 'Text:', text);
        
        // Set up event handlers
        utterance.onstart = () => {
            isSpeaking = true;
            currentUtterance = utterance;
            console.log('Started speaking:', text.substring(0, 50) + '...');
        };
        
        utterance.onend = () => {
            isSpeaking = false;
            currentUtterance = null;
            console.log('Finished speaking');
            resolve();
        };
        
        utterance.onerror = (event) => {
            isSpeaking = false;
            currentUtterance = null;
            console.error('Speech error:', event.error, 'Message:', event.message);
            console.error('Error event details:', event);
            reject(new Error(event.error));
        };
        
        // Start speaking with additional checks
        try {
            console.log('Calling speechSynthesis.speak()...');
            speechSynthesis.speak(utterance);
            console.log('speechSynthesis.speak() called successfully');
        } catch (error) {
            console.error('Error calling speechSynthesis.speak():', error);
            reject(error);
        }
    });
}

// Stop current speech
function stopSpeaking() {
    if (isSpeaking) {
        speechSynthesis.cancel();
        isSpeaking = false;
        currentUtterance = null;
    }
}

// Speak teacher message (Japanese female voice)
function speakTeacherMessage(text) {
    console.log('speakTeacherMessage called with:', text);
    
    // Handle browser permission issues by requesting user interaction first
    if (speechSynthesis.paused) {
        speechSynthesis.resume();
    }
    
    return speakText(text, 'japanese-female', 1.2, 1.1); // Faster rate for teacher
}

// Speak transcribed user text (Japanese male voice)
function speakTranscribedText(text) {
    console.log('speakTranscribedText called with:', text);
    
    // Handle browser permission issues by requesting user interaction first
    if (speechSynthesis.paused) {
        speechSynthesis.resume();
    }
    
    return speakText(text, 'japanese-male', 1.0, 0.9);
}

// Get speaking status
function getSpeakingStatus() {
    return {
        isSpeaking: isSpeaking,
        hasTeacherVoice: !!selectedJapaneseFemaleVoice,
        hasStudentVoice: !!selectedJapaneseMaleVoice
    };
}

// Get available Japanese voices (separated by likely gender)
function getAvailableJapaneseVoices() {
    return japaneseVoices.map(voice => ({
        name: voice.name,
        lang: voice.lang,
        gender: voice.gender || 'unknown',
        isSelectedTeacher: voice === selectedJapaneseFemaleVoice,
        isSelectedStudent: voice === selectedJapaneseMaleVoice
    }));
}

// Set Japanese teacher voice by name
function setJapaneseTeacherVoice(voiceName) {
    const voice = japaneseVoices.find(v => v.name === voiceName);
    if (voice) {
        selectedJapaneseFemaleVoice = voice;
        console.log('Teacher voice changed to:', voice.name);
        return true;
    } else {
        console.error('Voice not found:', voiceName);
        console.log('Available Japanese voices:', japaneseVoices.map(v => v.name));
        return false;
    }
}

// Set Japanese student voice by name
function setJapaneseStudentVoice(voiceName) {
    const voice = japaneseVoices.find(v => v.name === voiceName);
    if (voice) {
        selectedJapaneseMaleVoice = voice;
        console.log('Student voice changed to:', voice.name);
        return true;
    } else {
        console.error('Voice not found:', voiceName);
        console.log('Available Japanese voices:', japaneseVoices.map(v => v.name));
        return false;
    }
}

// Initialize voices when the page loads
document.addEventListener('DOMContentLoaded', () => {
    initializeVoices();
});

// Also initialize if the script is loaded after DOMContentLoaded
if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', initializeVoices);
} else {
    initializeVoices();
}

// Make functions globally available
window.speakText = speakText;
window.speakTeacherMessage = speakTeacherMessage;
window.speakTranscribedText = speakTranscribedText;
window.stopSpeaking = stopSpeaking;
window.getSpeakingStatus = getSpeakingStatus;
window.getAvailableJapaneseVoices = getAvailableJapaneseVoices;
window.setJapaneseTeacherVoice = setJapaneseTeacherVoice;
window.setJapaneseStudentVoice = setJapaneseStudentVoice;

// Test function to verify TTS is working
window.testTTS = function() {
    console.log('Testing Japanese TTS...');
    console.log('Available voices:', speechSynthesis.getVoices().length);
    console.log('Selected teacher voice:', selectedJapaneseFemaleVoice?.name);
    console.log('Selected student voice:', selectedJapaneseMaleVoice?.name);
    
    // Test Japanese male voice specifically
    console.log('Testing Japanese student voice...');
    speakTranscribedText('こんにちは、私は学生です。');
};

// Enhanced test function for debugging Japanese voices
window.testJapaneseVoices = function() {
    console.log('=== JAPANESE VOICE TEST ===');
    console.log('Selected teacher voice:', selectedJapaneseFemaleVoice);
    console.log('Selected student voice:', selectedJapaneseMaleVoice);
    console.log('Japanese voices available:', japaneseVoices.length);
    
    if (japaneseVoices.length > 0) {
        console.log('All Japanese voices:');
        japaneseVoices.forEach((voice, i) => {
            console.log(`${i}: ${voice.name} (${voice.lang}) [${voice.gender || 'unknown'}]`);
        });
        
        // Test teacher voice
        if (selectedJapaneseFemaleVoice) {
            console.log('Testing teacher voice:', selectedJapaneseFemaleVoice.name);
            speakTeacherMessage('私は先生です。今日はいい天気ですね。');
        }
        
        // Test student voice
        setTimeout(() => {
            if (selectedJapaneseMaleVoice) {
                console.log('Testing student voice:', selectedJapaneseMaleVoice.name);
                speakTranscribedText('はい、とてもいい天気です。ありがとうございます。');
            }
        }, 3000);
    } else {
        console.log('No Japanese voices found!');
        console.log('All available voices:');
        speechSynthesis.getVoices().forEach((voice, i) => {
            console.log(`${i}: ${voice.name} (${voice.lang})`);
        });
    }
};

// Helper function to list all available voices
window.listAllVoices = function() {
    console.log('=== ALL AVAILABLE VOICES ===');
    const voices = speechSynthesis.getVoices();
    voices.forEach((voice, index) => {
        console.log(`${index}: ${voice.name} (${voice.lang}) [${voice.gender || 'unknown gender'}]`);
    });
    console.log(`\n=== JAPANESE VOICES (${japaneseVoices.length}) ===`);
    getAvailableJapaneseVoices().forEach((voice, index) => {
        const indicators = [];
        if (voice.isSelectedTeacher) indicators.push('TEACHER');
        if (voice.isSelectedStudent) indicators.push('STUDENT');
        const indicator = indicators.length > 0 ? ` ← ${indicators.join(', ')}` : '';
        console.log(`${index}: ${voice.name} (${voice.lang}) [${voice.gender}]${indicator}`);
    });
};