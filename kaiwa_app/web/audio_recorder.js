let mediaRecorder;
let audioChunks = [];

async function startRecording() {
    try {
        const stream = await navigator.mediaDevices.getUserMedia({ audio: true });
        mediaRecorder = new MediaRecorder(stream);
        audioChunks = [];
        
        mediaRecorder.ondataavailable = function(event) {
            if (event.data.size > 0) {
                audioChunks.push(event.data);
            }
        };
        
        mediaRecorder.onstop = function() {
            const audioBlob = new Blob(audioChunks, { type: 'audio/wav' });
            sendToWhisper(audioBlob);
        };
        
        mediaRecorder.start();
        console.log('Recording started');
        return true;
    } catch (error) {
        console.error('Error starting recording:', error);
        return false;
    }
}

function stopRecording() {
    if (mediaRecorder && mediaRecorder.state === 'recording') {
        mediaRecorder.stop();
        mediaRecorder.stream.getTracks().forEach(track => track.stop());
        console.log('Recording stopped');
    }
}

function playRecording(audioBlob) {
    const url = URL.createObjectURL(audioBlob);
    const audio = new Audio(url);
    audio.play();
    console.log('Playing recording');
}

async function sendToWhisper(audioBlob) {
    try {
        console.log('Sending audio to Whisper server...');
        
        // Create FormData to send audio file
        const formData = new FormData();
        formData.append('audio', audioBlob, 'recording.wav');
        
        // Send to local Whisper server
        const response = await fetch('http://localhost:5000/transcribe', {
            method: 'POST',
            body: formData
        });
        
        if (!response.ok) {
            throw new Error(`HTTP error! status: ${response.status}`);
        }
        
        const result = await response.json();
        
        if (result.success) {
            console.log('Transcription successful:', result.text);
            
            // Call Flutter callback with transcribed text
            if (window.onTranscriptionComplete) {
                window.onTranscriptionComplete(result.text);
            }
            
            // Also play the original recording
            playRecording(audioBlob);
        } else {
            console.error('Transcription failed:', result.error);
            // Still play the recording even if transcription fails
            playRecording(audioBlob);
        }
        
    } catch (error) {
        console.error('Error sending to Whisper:', error);
        // Play the recording even if Whisper service is unavailable
        playRecording(audioBlob);
        
        // Notify Flutter about the error
        if (window.onTranscriptionError) {
            window.onTranscriptionError(error.message);
        }
    }
}

function isRecording() {
    return mediaRecorder && mediaRecorder.state === 'recording';
}