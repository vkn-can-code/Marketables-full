import React, { useRef, useCallback, useState, useEffect } from 'react';
import Webcam from 'react-webcam';

interface FaceScannerProps {
  onCapture: (images: string[]) => void; // returns multiple frames
  isLoading: boolean;
  buttonText?: string;
  mode?: 'enroll' | 'verify' | 'login'; // enroll = 5 shots, verify/login = 3 shots
}

export const FaceScanner: React.FC<FaceScannerProps> = ({
  onCapture,
  isLoading,
  buttonText = 'Scan Face',
  mode = 'verify',
}) => {
  const webcamRef = useRef<Webcam>(null);
  const [error, setError] = useState<string | null>(null);
  const [capturing, setCapturing] = useState(false);
  const [captureCount, setCaptureCount] = useState(0);
  const [cameraReady, setCameraReady] = useState(false);
  const framesRef = useRef<string[]>([]);

  const totalFrames = mode === 'enroll' ? 5 : 3;

  // Auto-start capture sequence when button is clicked
  const startCapture = useCallback(async () => {
    if (!webcamRef.current || capturing) return;
    setCapturing(true);
    setCaptureCount(0);
    framesRef.current = [];
    setError(null);

    const frames: string[] = [];
    for (let i = 0; i < totalFrames; i++) {
      await new Promise(res => setTimeout(res, i === 0 ? 200 : 400));
      const img = webcamRef.current?.getScreenshot();
      if (img) {
        frames.push(img);
        setCaptureCount(i + 1);
      }
    }

    if (frames.length < 1) {
      setError('Failed to capture image. Please allow camera access.');
      setCapturing(false);
      return;
    }

    setCapturing(false);
    onCapture(frames);
  }, [capturing, totalFrames, onCapture]);

  const hints = mode === 'enroll'
    ? 'Look straight into the camera. Stay still while we capture 5 photos.'
    : 'Look straight into the camera to verify your identity.';

  return (
    <div className="flex flex-col items-center gap-4 w-full">
      {/* Camera viewport */}
      <div className="relative w-64 h-64 rounded-2xl overflow-hidden shadow-2xl bg-gray-900">
        <Webcam
          audio={false}
          ref={webcamRef}
          screenshotFormat="image/jpeg"
          screenshotQuality={0.95}
          videoConstraints={{ width: 640, height: 640, facingMode: 'user' }}
          onUserMediaError={() => setError('Camera access denied. Please allow camera permissions.')}
          onUserMedia={() => setCameraReady(true)}
          className="object-cover w-full h-full scale-x-[-1]"
        />

        {/* Face oval guide */}
        <div className="absolute inset-0 flex items-center justify-center pointer-events-none">
          <div className={`w-44 h-52 rounded-full border-4 transition-colors duration-300 ${
            capturing ? 'border-green-400 shadow-[0_0_20px_rgba(74,222,128,0.6)]'
                      : 'border-blue-400 shadow-[0_0_20px_rgba(96,165,250,0.4)]'
          }`} />
        </div>

        {/* Corner brackets */}
        <div className="absolute inset-0 pointer-events-none">
          {[['top-6 left-6', 'border-t-4 border-l-4 rounded-tl-lg'],
            ['top-6 right-6', 'border-t-4 border-r-4 rounded-tr-lg'],
            ['bottom-6 left-6', 'border-b-4 border-l-4 rounded-bl-lg'],
            ['bottom-6 right-6', 'border-b-4 border-r-4 rounded-br-lg']
          ].map(([pos, cls], i) => (
            <div key={i} className={`absolute ${pos} w-8 h-8 border-white/60 ${cls}`} />
          ))}
        </div>

        {/* Capture progress overlay */}
        {capturing && (
          <div className="absolute bottom-3 left-0 right-0 flex justify-center gap-1.5 pointer-events-none">
            {Array.from({ length: totalFrames }).map((_, i) => (
              <div key={i} className={`w-2.5 h-2.5 rounded-full transition-all duration-300 ${
                i < captureCount ? 'bg-green-400 scale-125' : 'bg-white/30'
              }`} />
            ))}
          </div>
        )}

        {/* Scan line animation when idle */}
        {!capturing && cameraReady && (
          <div className="absolute top-0 left-0 w-full h-full pointer-events-none overflow-hidden">
            <div className="w-full h-0.5 bg-blue-400/50 shadow-[0_0_10px_rgba(96,165,250,0.8)] animate-[scanline_2s_ease-in-out_infinite]" />
          </div>
        )}
      </div>

      {/* Hint text */}
      <p className="text-gray-500 text-xs text-center max-w-[240px] leading-relaxed">{hints}</p>

      {error && <p className="text-red-500 text-sm font-medium text-center">{error}</p>}

      {/* Capture button */}
      <button
        onClick={startCapture}
        disabled={isLoading || capturing || !cameraReady}
        className="w-full max-w-[256px] relative overflow-hidden bg-blue-600 hover:bg-blue-700 text-white font-bold py-3 px-6 rounded-xl transition-all shadow-lg disabled:opacity-50 disabled:cursor-not-allowed"
      >
        {(isLoading || capturing) ? (
          <span className="flex items-center justify-center gap-2">
            <svg className="animate-spin h-5 w-5 text-white" xmlns="http://www.w3.org/2000/svg" fill="none" viewBox="0 0 24 24">
              <circle className="opacity-25" cx="12" cy="12" r="10" stroke="currentColor" strokeWidth="4" />
              <path className="opacity-75" fill="currentColor" d="M4 12a8 8 0 018-8V0C5.373 0 0 5.373 0 12h4zm2 5.291A7.962 7.962 0 014 12H0c0 3.042 1.135 5.824 3 7.938l3-2.647z" />
            </svg>
            {capturing ? `Capturing ${captureCount}/${totalFrames}...` : 'Processing...'}
          </span>
        ) : buttonText}
      </button>

      <style>{`
        @keyframes scanline {
          0% { transform: translateY(0); }
          50% { transform: translateY(256px); }
          100% { transform: translateY(0); }
        }
      `}</style>
    </div>
  );
};
