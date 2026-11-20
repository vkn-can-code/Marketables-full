import React, { useState, useEffect } from 'react';
import { useNavigate } from 'react-router-dom';
import { 
  ArrowLeft, 
  Eye, 
  EyeOff, 
  Camera, 
  AlertCircle, 
  Loader2, 
  KeyRound
} from 'lucide-react';
import { FaceScanner } from '../components/FaceScanner';

interface LoginProps {
  onLogin: (role: 'admin' | 'faculty' | 'student') => void;
}

// -------------------------------------------------------------
// Logo Lockup Component (Matching Reference Mockup)
// -------------------------------------------------------------
const LogoLockup: React.FC = () => (
  <div className="flex items-center gap-3">
    <div className="w-[46px] h-[46px] rounded-xl bg-white border-2 border-black p-1 flex items-center justify-center shadow-sm shrink-0 overflow-hidden">
      <img 
        src="/marketable-icon.png" 
        alt="EduStream" 
        className="w-full h-full object-contain" 
      />
    </div>
    <div className="flex flex-col">
      <span className="text-[20px] font-black tracking-tight text-[#0F172A] leading-none">Edu<span className="text-indigo-600">Stream</span></span>
      <span className="text-[11px] font-semibold tracking-wider uppercase text-gray-500 mt-0.5">Enterprise Learning</span>
    </div>
  </div>
);

// -------------------------------------------------------------
// Error Banner
// -------------------------------------------------------------
const ErrorBanner: React.FC<{ message: string }> = ({ message }) => (
  <div className="mb-5 p-3.5 bg-rose-50 border border-rose-200/80 rounded-2xl text-xs sm:text-sm text-rose-700 flex items-start gap-2.5 animate-in fade-in duration-200">
    <AlertCircle className="w-4 h-4 text-rose-600 shrink-0 mt-0.5" />
    <span className="leading-snug font-medium">{message}</span>
  </div>
);

// -------------------------------------------------------------
// Main Login Component
// -------------------------------------------------------------
export default function Login({ onLogin }: LoginProps) {
  const [email, setEmail] = useState(() => localStorage.getItem('rememberedEmail') || '');
  const [password, setPassword] = useState('');
  const [rememberMe, setRememberMe] = useState(() => !!localStorage.getItem('rememberedEmail'));
  const [showPassword, setShowPassword] = useState(false);
  const [error, setError] = useState('');
  const [isLoading, setIsLoading] = useState(false);

  // 'CREDENTIALS'    → enter email/password
  // 'FACE_VERIFY'    → face scan after login (if face enrolled)
  // 'FACE_ENROLL'    → face registration (first time)
  // 'FORGOT_PASSWORD'→ request reset link
  // 'RESET_PASSWORD' → reset password form
  const [step, setStep] = useState<'CREDENTIALS' | 'FACE_VERIFY' | 'FACE_ENROLL' | 'FORGOT_PASSWORD' | 'RESET_PASSWORD'>('CREDENTIALS');

  // Temp token from auth step
  const [tempToken, setTempToken] = useState<string | null>(null);
  const [tempUser, setTempUser] = useState<any>(null);

  const navigate = useNavigate();

  useEffect(() => {
    const params = new URLSearchParams(window.location.search);
    if (params.get('token')) {
      setStep('RESET_PASSWORD');
    }
  }, []);

  const finalizeLogin = (token: string, user: any) => {
    localStorage.setItem('token', token);
    localStorage.setItem('user', JSON.stringify(user));
    if (rememberMe) {
      localStorage.setItem('rememberedEmail', email);
    } else {
      localStorage.removeItem('rememberedEmail');
    }
    const roleStr = String(user?.role || '').trim().toLowerCase();
    const parsedRole = (roleStr.includes('admin') || roleStr === 'superadmin') ? 'admin' : (roleStr === 'student' ? 'student' : 'admin');
    onLogin(parsedRole as 'admin' | 'faculty' | 'student');
  };

  const dataURItoBlobSafely = (dataURI: string) => {
    const parts = dataURI.split(',');
    const mimeString = parts[0].split(':')[1].split(';')[0];
    let byteString = decodeURIComponent(parts[1]);
    while (byteString.length % 4 !== 0) byteString += '=';
    const decoded = atob(byteString);
    const ab = new ArrayBuffer(decoded.length);
    const ia = new Uint8Array(ab);
    for (let i = 0; i < decoded.length; i++) ia[i] = decoded.charCodeAt(i);
    return new Blob([ab], { type: mimeString });
  };

  const handleForgotPassword = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!email) { setError('Email is required'); return; }
    setError('');
    setIsLoading(true);
    try {
      const res = await fetch('/api/auth/forgot-password', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ email: email.toLowerCase() })
      });
      const data = await res.json();
      if (!res.ok) throw new Error(data.error || 'Failed to send link');
      alert('Password reset link has been sent to your email.');
      setStep('CREDENTIALS');
    } catch (err: any) {
      setError(err.message);
    } finally {
      setIsLoading(false);
    }
  };

  const handleResetPassword = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!password) { setError('New password is required'); return; }
    setError('');
    setIsLoading(true);
    try {
      const token = new URLSearchParams(window.location.search).get('token');
      const res = await fetch('/api/auth/reset-password', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ token, newPassword: password })
      });
      const data = await res.json();
      if (!res.ok) throw new Error(data.error || 'Failed to reset password');
      alert('Password reset successfully! You can now log in.');
      window.location.href = '/login';
    } catch (err: any) {
      setError(err.message);
    } finally {
      setIsLoading(false);
    }
  };

  const handleAuth = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!email || !password) { setError('Email and Password are required'); return; }
    setError('');
    setIsLoading(true);

    try {
      const deviceId = localStorage.getItem('deviceId') || 'web-' + crypto.randomUUID();
      localStorage.setItem('deviceId', deviceId);

      const endpoint = '/api/auth/login';
      const body = { email: email.toLowerCase(), password, deviceId };

      const res = await fetch(endpoint, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(body)
      });
      const data = await res.json();
      
      if (!res.ok) {
        throw new Error(data.error || 'Authentication failed');
      }

      const userRole = String(data.user?.role || '').trim().toUpperCase();
      const userEmail = String(data.user?.email || email || '').trim().toLowerCase();
      
      const isAdmin = userRole === 'ADMIN' || 
                      userRole === 'SUPERADMIN' || 
                      userRole === 'FACULTY' || 
                      userRole.includes('ADMIN') || 
                      userEmail.includes('admin') ||
                      userRole !== 'STUDENT';

      // Admins and non-students NEVER require face verification
      if (isAdmin) {
        finalizeLogin(data.token, data.user);
        return;
      }

      setTempToken(data.token);
      setTempUser(data.user);

      // Has face enrolled → verify it
      if (data.user.isFaceEnrolled) {
        setStep('FACE_VERIFY');
        setIsLoading(false);
        return;
      }

      // No face yet → enroll it
      setStep('FACE_ENROLL');
      setIsLoading(false);
    } catch (err: any) {
      setError(err.message);
      setIsLoading(false);
    }
  };

  // STEP: Face verify
  const handleFaceVerify = async (images: string[]) => {
    setIsLoading(true);
    setError('');

    const deviceId = localStorage.getItem('deviceId') || 'web-' + crypto.randomUUID();
    localStorage.setItem('deviceId', deviceId);

    let lastError = 'Face not recognized. Please ensure good lighting and look straight at the camera.';

    for (let i = 0; i < images.length; i++) {
      let blob: Blob;
      try { 
        blob = dataURItoBlobSafely(images[i]); 
      } catch (e: any) { 
        continue; 
      }

      try {
        const formData = new FormData();
        formData.append('image', blob, `face_${i}.jpg`);
        formData.append('deviceId', deviceId);

        const res = await fetch('/api/auth/face/verify', {
          method: 'POST',
          headers: { 'Authorization': `Bearer ${tempToken}` },
          body: formData
        });
        const data = await res.json();
        if (res.ok && data.success) {
          finalizeLogin(tempToken as string, tempUser);
          setIsLoading(false);
          return;
        }
        if (data.error) {
          lastError = data.error;
        }
      } catch (err: any) {
        lastError = err.message || lastError;
      }
    }

    setError(lastError);
    setIsLoading(false);
  };

  // STEP: Face enroll
  const handleFaceEnroll = async (images: string[]) => {
    setIsLoading(true);
    setError('');

    const deviceId = localStorage.getItem('deviceId') || 'web-' + crypto.randomUUID();
    localStorage.setItem('deviceId', deviceId);

    let enrolledCount = 0;
    let lastError = 'Failed to register face. Please ensure good lighting and face the camera directly.';

    for (let i = 0; i < images.length; i++) {
      let blob: Blob;
      try { 
        blob = dataURItoBlobSafely(images[i]); 
      } catch (e: any) { 
        continue; 
      }

      try {
        const formData = new FormData();
        formData.append('image', blob, `face_${i}.jpg`);
        formData.append('deviceId', deviceId);

        const res = await fetch('/api/auth/face/enroll', {
          method: 'POST',
          headers: { 'Authorization': `Bearer ${tempToken}` },
          body: formData
        });
        const data = await res.json();
        if (res.ok && data.success) {
          enrolledCount++;
        } else if (data.error) {
          lastError = data.error;
        }
      } catch (err: any) {
        lastError = err.message || lastError;
      }
    }

    if (enrolledCount > 0) {
      finalizeLogin(tempToken as string, tempUser);
      setIsLoading(false);
      return;
    }

    setError(lastError);
    setIsLoading(false);
  };

  // -------------------------------------------------------------
  // VIEW: FORGOT PASSWORD
  // -------------------------------------------------------------
  if (step === 'FORGOT_PASSWORD') {
    return (
      <div className="min-h-screen relative flex flex-col justify-end md:justify-center items-center bg-[#00227B] font-sans overflow-x-hidden md:p-6">
        <div 
          className="fixed inset-0 bg-cover bg-top md:hidden pointer-events-none z-0"
          style={{ backgroundImage: `url('/login-bg.jpg')` }}
        />

        <div className="w-full md:max-w-[480px] bg-white rounded-t-[36px] md:rounded-[40px] shadow-2xl p-7 sm:p-9 relative z-10 animate-in fade-in slide-in-from-bottom-8 duration-300">
          <button 
            type="button" 
            onClick={() => { setStep('CREDENTIALS'); setError(''); }} 
            className="inline-flex items-center gap-1.5 text-xs font-semibold text-slate-500 hover:text-slate-800 mb-6 transition-colors cursor-pointer"
          >
            <ArrowLeft className="w-3.5 h-3.5" /> Back to Sign In
          </button>

          <div className="text-center mb-6">
            <div className="w-12 h-12 bg-blue-50 text-blue-600 rounded-2xl flex items-center justify-center mx-auto mb-3 border border-blue-100">
              <KeyRound className="w-6 h-6" />
            </div>
            <h2 className="text-2xl font-bold text-slate-900 tracking-tight">Forgot Password</h2>
            <p className="text-xs sm:text-sm text-slate-500 mt-1">
              Enter your email and we'll send you a password reset link.
            </p>
          </div>

          {error && <ErrorBanner message={error} />}

          <form className="space-y-4" onSubmit={handleForgotPassword}>
            <div>
              <label className="block text-xs font-semibold uppercase tracking-wider text-slate-700 mb-1.5">
                Email Address
              </label>
              <input 
                type="email" 
                required 
                placeholder="you@example.com"
                value={email} 
                onChange={(e) => setEmail(e.target.value)}
                className="w-full px-4 py-3.5 bg-white border border-slate-200 rounded-2xl text-[15px] text-slate-900 placeholder:text-slate-400 focus:bg-white focus:border-blue-600 focus:ring-4 focus:ring-blue-600/10 outline-none transition-all font-medium" 
              />
            </div>

            <button 
              type="submit" 
              disabled={isLoading}
              className="w-full py-4 px-6 bg-[#0A2AB1] hover:bg-[#082294] text-white font-bold text-[15px] rounded-full shadow-lg shadow-blue-900/25 transition-all duration-200 flex items-center justify-center gap-2 disabled:opacity-60 disabled:cursor-not-allowed mt-2 cursor-pointer"
            >
              {isLoading ? (
                <>
                  <Loader2 className="w-4 h-4 animate-spin" />
                  Sending Link...
                </>
              ) : (
                'Send Reset Link'
              )}
            </button>
          </form>
        </div>
      </div>
    );
  }

  // -------------------------------------------------------------
  // VIEW: RESET PASSWORD
  // -------------------------------------------------------------
  if (step === 'RESET_PASSWORD') {
    return (
      <div className="min-h-screen relative flex flex-col justify-end md:justify-center items-center bg-[#00227B] font-sans overflow-x-hidden md:p-6">
        <div 
          className="fixed inset-0 bg-cover bg-top md:hidden pointer-events-none z-0"
          style={{ backgroundImage: `url('/login-bg.jpg')` }}
        />

        <div className="w-full md:max-w-[480px] bg-white rounded-t-[36px] md:rounded-[40px] shadow-2xl p-7 sm:p-9 relative z-10 animate-in fade-in slide-in-from-bottom-8 duration-300">
          <div className="text-center mb-6">
            <div className="w-12 h-12 bg-blue-50 text-blue-600 rounded-2xl flex items-center justify-center mx-auto mb-3 border border-blue-100">
              <KeyRound className="w-6 h-6" />
            </div>
            <h2 className="text-2xl font-bold text-slate-900 tracking-tight">Create New Password</h2>
            <p className="text-xs sm:text-sm text-slate-500 mt-1">
              Enter your new secure password below
            </p>
          </div>

          {error && <ErrorBanner message={error} />}

          <form className="space-y-4" onSubmit={handleResetPassword}>
            <div>
              <label className="block text-xs font-semibold uppercase tracking-wider text-slate-700 mb-1.5">
                New Password
              </label>
              <div className="relative">
                <input 
                  type={showPassword ? 'text' : 'password'}
                  required 
                  placeholder="••••••••••••"
                  value={password} 
                  onChange={(e) => setPassword(e.target.value)}
                  className="w-full pl-4 pr-11 py-3.5 bg-white border border-slate-200 rounded-2xl text-[15px] text-slate-900 placeholder:text-slate-400 focus:bg-white focus:border-blue-600 focus:ring-4 focus:ring-blue-600/10 outline-none transition-all font-medium" 
                />
                <button
                  type="button"
                  onClick={() => setShowPassword(!showPassword)}
                  className="absolute right-3.5 top-1/2 -translate-y-1/2 text-slate-400 hover:text-slate-600 transition-colors p-1 cursor-pointer"
                >
                  {showPassword ? <EyeOff className="w-4 h-4" /> : <Eye className="w-4 h-4" />}
                </button>
              </div>
            </div>

            <button 
              type="submit" 
              disabled={isLoading}
              className="w-full py-4 px-6 bg-[#0A2AB1] hover:bg-[#082294] text-white font-bold text-[15px] rounded-full shadow-lg shadow-blue-900/25 transition-all duration-200 flex items-center justify-center gap-2 disabled:opacity-60 disabled:cursor-not-allowed mt-2 cursor-pointer"
            >
              {isLoading ? (
                <>
                  <Loader2 className="w-4 h-4 animate-spin" />
                  Updating Password...
                </>
              ) : (
                'Reset Password'
              )}
            </button>
          </form>
        </div>
      </div>
    );
  }

  // -------------------------------------------------------------
  // VIEW: FACE ENROLL
  // -------------------------------------------------------------
  if (step === 'FACE_ENROLL') {
    return (
      <div className="min-h-screen relative flex flex-col justify-end md:justify-center items-center bg-[#00227B] font-sans overflow-x-hidden md:p-6">
        <div 
          className="fixed inset-0 bg-cover bg-top md:hidden pointer-events-none z-0"
          style={{ backgroundImage: `url('/login-bg.jpg')` }}
        />

        <div className="max-w-md w-full bg-white p-7 sm:p-8 rounded-t-[36px] md:rounded-[40px] shadow-2xl text-center relative z-10 animate-in fade-in slide-in-from-bottom-8 duration-300">
          <div className="w-14 h-14 bg-blue-50 border border-blue-100 rounded-2xl flex items-center justify-center mx-auto mb-4 shadow-sm">
            <Camera className="w-7 h-7 text-blue-600" />
          </div>
          <h2 className="text-2xl font-bold text-slate-900 mb-1 tracking-tight">Register Your Face</h2>
          <p className="text-slate-500 mb-4 text-xs sm:text-sm">
            This is a one-time biometric security setup for your Marketable account.
          </p>

          <div className="inline-flex items-center gap-2 px-3 py-1.5 rounded-full bg-slate-50 border border-slate-200/70 mb-6">
            <span className="w-5 h-5 rounded-full bg-emerald-500 text-white text-[10px] flex items-center justify-center font-bold">✓</span>
            <span className="text-xs text-slate-500">Authenticated</span>
            <span className="text-slate-300">→</span>
            <span className="w-5 h-5 rounded-full bg-blue-600 text-white text-[10px] flex items-center justify-center font-bold">2</span>
            <span className="text-xs font-semibold text-blue-600">Biometric Enroll</span>
          </div>

          <div className="rounded-2xl overflow-hidden border border-slate-100 bg-slate-50 p-2">
            <FaceScanner onCapture={handleFaceEnroll} isLoading={isLoading} buttonText="Register Face" mode="enroll" />
          </div>

          {error && <div className="mt-4"><ErrorBanner message={error} /></div>}
        </div>
      </div>
    );
  }

  // -------------------------------------------------------------
  // VIEW: FACE VERIFY
  // -------------------------------------------------------------
  if (step === 'FACE_VERIFY') {
    return (
      <div className="min-h-screen relative flex flex-col justify-end md:justify-center items-center bg-[#00227B] font-sans overflow-x-hidden md:p-6">
        <div 
          className="fixed inset-0 bg-cover bg-top md:hidden pointer-events-none z-0"
          style={{ backgroundImage: `url('/login-bg.jpg')` }}
        />

        <div className="max-w-md w-full bg-white p-7 sm:p-8 rounded-t-[36px] md:rounded-[40px] shadow-2xl text-center relative z-10 animate-in fade-in slide-in-from-bottom-8 duration-300">
          <div className="w-14 h-14 bg-blue-50 border border-blue-100 rounded-2xl flex items-center justify-center mx-auto mb-4 shadow-sm">
            <Camera className="w-7 h-7 text-blue-600" />
          </div>
          <h2 className="text-2xl font-bold text-slate-900 mb-1 tracking-tight">Face Verification</h2>
          <p className="text-slate-500 mb-4 text-xs sm:text-sm">
            Welcome back, <strong className="text-slate-800">{tempUser?.fullName?.split(' ')[0] || 'there'}</strong>! Look into the camera to sign in.
          </p>

          <div className="inline-flex items-center gap-2 px-3 py-1.5 rounded-full bg-slate-50 border border-slate-200/70 mb-6">
            <span className="w-5 h-5 rounded-full bg-emerald-500 text-white text-[10px] flex items-center justify-center font-bold">✓</span>
            <span className="text-xs text-slate-500">Authenticated</span>
            <span className="text-slate-300">→</span>
            <span className="w-5 h-5 rounded-full bg-blue-600 text-white text-[10px] flex items-center justify-center font-bold">2</span>
            <span className="text-xs font-semibold text-blue-600">Verification</span>
          </div>

          <div className="rounded-2xl overflow-hidden border border-slate-100 bg-slate-50 p-2">
            <FaceScanner onCapture={handleFaceVerify} isLoading={isLoading} buttonText="Verify Face" mode="verify" />
          </div>

          {error && <div className="mt-4"><ErrorBanner message={error} /></div>}

          <button 
            type="button"
            onClick={() => { setStep('CREDENTIALS'); setError(''); }}
            className="mt-5 inline-flex items-center gap-1.5 text-xs text-slate-500 hover:text-slate-800 font-medium transition-colors cursor-pointer"
          >
            <ArrowLeft className="w-3.5 h-3.5" /> Back to login
          </button>
        </div>
      </div>
    );
  }

  // -------------------------------------------------------------
  // VIEW: MAIN CREDENTIALS LOGIN (EXACT PC & MOBILE MOCKUPS)
  // -------------------------------------------------------------
  return (
    <div className="min-h-screen relative flex flex-col justify-end md:justify-center items-center bg-[#00227B] md:p-6 lg:p-10 font-sans overflow-x-hidden selection:bg-[#0A2AB1] selection:text-white">
      {/* Background on Mobile: fluid wallpaper */}
      <div 
        className="fixed inset-0 bg-cover bg-top md:hidden pointer-events-none z-0"
        style={{ backgroundImage: `url('/login-bg.jpg')` }}
      />

      {/* Main Container Card:
          On mobile: rounded-t-[36px], full width bottom-sheet
          On PC: rounded-[48px] max-w-[960px] 2-column layout matching reference screenshot */}
      <div className="w-full md:max-w-[940px] lg:max-w-[980px] bg-white rounded-t-[36px] md:rounded-[48px] shadow-2xl relative z-10 animate-in fade-in slide-in-from-bottom-6 md:slide-in-from-bottom-4 duration-300 overflow-hidden md:p-2.5">
        
        <div className="grid grid-cols-1 md:grid-cols-2 items-stretch min-h-[580px] lg:min-h-[600px]">
          
          {/* Left Column: Form Section */}
          <div className="px-7 pt-9 pb-10 sm:px-10 md:px-12 md:py-10 flex flex-col justify-center items-center md:items-start">
            <div className="w-full max-w-[365px] mx-auto md:mx-0 flex flex-col justify-center">
              
              {/* Logo Lockup */}
              <LogoLockup />

              {/* Heading Section */}
              <div className="mt-7 mb-6">
                <h1 className="text-[32px] sm:text-[34px] font-extrabold text-[#0B1528] tracking-tight leading-none">
                  Welcome back.
                </h1>
                <p className="text-[14px] text-[#64748B] font-medium mt-2">
                  Log in to your account to continue.
                </p>
              </div>

              {/* Error Banner */}
              {error && <ErrorBanner message={error} />}

              {/* Form Controls */}
              <form className="space-y-4" onSubmit={handleAuth}>
                {/* Email field */}
                <div>
                  <label className="block text-[13px] font-bold text-[#1E293B] mb-1.5">
                    Email address
                  </label>
                  <input 
                    type="email" 
                    required 
                    placeholder="you@example.com"
                    value={email} 
                    onChange={(e) => setEmail(e.target.value)}
                    className="w-full px-4 py-3 bg-white border border-[#E2E8F0] rounded-xl text-[14px] placeholder-[#94A3B8] text-[#0F172A] focus:outline-none focus:border-[#0A2AB1] focus:ring-4 focus:ring-[#0A2AB1]/10 transition-all font-medium" 
                  />
                </div>
                
                {/* Password field */}
                <div>
                  <label className="block text-[13px] font-bold text-[#1E293B] mb-1.5">
                    Password
                  </label>
                  <div className="relative">
                    <input 
                      type={showPassword ? 'text' : 'password'}
                      required 
                      placeholder="••••••••••••"
                      value={password} 
                      onChange={(e) => setPassword(e.target.value)}
                      className="w-full pl-4 pr-11 py-3 bg-white border border-[#E2E8F0] rounded-xl text-[14px] placeholder-[#94A3B8] text-[#0F172A] focus:outline-none focus:border-[#0A2AB1] focus:ring-4 focus:ring-[#0A2AB1]/10 transition-all font-medium" 
                    />
                    <button
                      type="button"
                      onClick={() => setShowPassword(!showPassword)}
                      className="absolute right-3.5 top-1/2 -translate-y-1/2 text-slate-400 hover:text-slate-600 transition-colors p-1 cursor-pointer"
                      aria-label={showPassword ? 'Hide password' : 'Show password'}
                    >
                      {showPassword ? <EyeOff className="w-4 h-4" /> : <Eye className="w-4 h-4" />}
                    </button>
                  </div>
                </div>

                {/* Remember me & Forgot password Row */}
                <div className="flex items-center justify-between pt-1">
                  <label className="flex items-center gap-2 cursor-pointer select-none">
                    <input 
                      type="checkbox"
                      checked={rememberMe}
                      onChange={(e) => setRememberMe(e.target.checked)}
                      className="w-4 h-4 rounded border-slate-300 text-[#0A2AB1] focus:ring-[#0A2AB1] cursor-pointer accent-[#0A2AB1]"
                    />
                    <span className="text-[13px] font-medium text-slate-600">Remember me</span>
                  </label>
                  <button 
                    type="button" 
                    onClick={() => { setStep('FORGOT_PASSWORD'); setError(''); }} 
                    className="text-[13px] font-semibold text-[#0A2AB1] hover:underline transition-colors cursor-pointer"
                  >
                    Forgot password?
                  </button>
                </div>

                {/* Log in CTA Pill */}
                <button 
                  type="submit" 
                  disabled={isLoading}
                  className="w-full py-3.5 px-6 bg-[#0A2AB1] hover:bg-[#082294] active:scale-[0.99] text-white font-bold text-[15px] rounded-full shadow-lg shadow-blue-900/25 transition-all duration-200 flex items-center justify-center gap-2 disabled:opacity-60 disabled:cursor-not-allowed mt-5 cursor-pointer"
                >
                  {isLoading ? (
                    <>
                      <Loader2 className="w-4 h-4 animate-spin" />
                      <span>Logging in...</span>
                    </>
                  ) : (
                    <>
                      <span>Log in</span>
                      <span className="text-base leading-none font-normal">→</span>
                    </>
                  )}
                </button>
              </form>

            </div>
          </div>

          {/* Right Column: Visual Artwork Panel (PC View Only) */}
          <div className="hidden md:flex p-1.5 items-stretch">
            <div className="w-full h-full min-h-[540px] rounded-[38px] overflow-hidden bg-[#001750] shadow-inner relative flex items-center justify-center">
              <img 
                src="/login-panel.png" 
                alt="Marketable Design Visual" 
                className="w-full h-full object-cover rounded-[38px]" 
              />
            </div>
          </div>

        </div>

      </div>
    </div>
  );
}
