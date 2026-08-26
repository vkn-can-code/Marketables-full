import React, { useState, useEffect } from 'react';
import { useNavigate } from 'react-router-dom';
import { ArrowLeft, BookOpen, Award, Users } from 'lucide-react';

interface LoginProps {
  onLogin: (role: 'admin' | 'faculty' | 'student') => void;
}

export default function Login({ onLogin }: LoginProps) {
  const [phoneNumber, setPhoneNumber] = useState('');
  const [error, setError] = useState('');
  const [isLoading, setIsLoading] = useState(false);
  const [scriptLoaded, setScriptLoaded] = useState(false);
  const navigate = useNavigate();

  useEffect(() => {
    // Load the MSG91 scripts
    const loadOtpScript = (urls: string[]) => {
      let i = 0;
      function attempt() {
        const s = document.createElement('script');
        s.src = urls[i];
        s.async = true;
        s.onload = () => {
          console.log('MSG91 Widget script loaded');
          setScriptLoaded(true);
        };
        s.onerror = () => {
          i++;
          if (i < urls.length) {
            attempt();
          }
        };
        document.head.appendChild(s);
      }
      attempt();
    };

    if (!(window as any).initSendOTP) {
        loadOtpScript([
        'https://verify.msg91.com/otp-provider.js',
        'https://verify.phone91.com/otp-provider.js'
        ]);
    } else {
        setScriptLoaded(true);
    }
  }, []);

  const handleWidgetLogin = async (token: string) => {
    setIsLoading(true);
    setError('');

    try {
      const deviceId = localStorage.getItem('deviceId') || 'web-' + crypto.randomUUID();
      localStorage.setItem('deviceId', deviceId);

      const res = await fetch('/api/auth/widget-login', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ token, deviceId, isRegister: false })
      });

      const data = await res.json();
      if (!res.ok) throw new Error(data.error || 'Widget verification failed');

      const roleStr = data.user.role?.toLowerCase();
      localStorage.setItem('token', data.token);
      localStorage.setItem('user', JSON.stringify(data.user));

      const parsedRole = roleStr === 'student' ? 'student' : (roleStr === 'admin' || roleStr === 'superadmin' ? 'admin' : 'student');
      onLogin(parsedRole as 'admin' | 'faculty' | 'student');
    } catch (err: any) {
      setError(err.message);
      setIsLoading(false);
    }
  };

  const handleSendOtp = (e: React.FormEvent) => {
    e.preventDefault();
    if (!scriptLoaded) {
        setError('Security script is still loading, please wait a moment.');
        return;
    }

    const digitsOnly = phoneNumber.replace(/\D/g, '');
    const tenDigitNumber = digitsOnly.slice(-10);
    
    if (tenDigitNumber.length !== 10) {
      setError('Please enter a valid 10-digit phone number');
      return;
    }

    setError('');
    // MSG91 widget typically expects the number with country code without the '+'
    const identifier = `91${tenDigitNumber}`;

    if (typeof (window as any).initSendOTP === 'function') {
        const configuration = {
            widgetId: "3667456d4f30353832393739",
            tokenAuth: "555623Tbab0aJ7Bx86a6ca524P1",
            identifier: identifier,
            success: (data: any) => {
                console.log('Widget success response', data);
                if (data.message) {
                    handleWidgetLogin(data.message);
                } else {
                    setError("Failed to retrieve token from widget");
                }
            },
            failure: (error: any) => {
                console.log('Widget failure reason', error);
                setError(error?.message || "Failed to authenticate via widget");
            },
        };
        (window as any).initSendOTP(configuration);
    } else {
        setError('Failed to initialize security widget.');
    }
  };

  return (
    <div className="min-h-screen flex bg-white font-sans text-gray-900 overflow-hidden">
      {/* Left Column - Form */}
      <div className="w-full lg:w-1/2 flex flex-col justify-center px-8 sm:px-16 lg:px-24 xl:px-32 relative z-10">
        <button 
          onClick={() => navigate('/')}
          className="absolute top-8 left-8 sm:left-12 flex items-center gap-2 text-sm font-bold text-gray-500 hover:text-blue-600 transition-colors"
        >
          <ArrowLeft className="w-4 h-4" /> Back to Home
        </button>

        <div className="max-w-md w-full mx-auto">
          <div className="mb-12">
            <img src="/Marketable.png" alt="Marketable Logo" className="h-10 w-auto mb-8" />
            <h1 className="text-4xl font-extrabold tracking-tight mb-3">Welcome Back</h1>
            <p className="text-gray-500 font-medium text-lg">Continue your learning journey.</p>
          </div>

          <form onSubmit={handleSendOtp} className="space-y-6">
            {error && (
              <div className="bg-red-50 text-red-700 p-4 rounded-xl text-sm font-medium border border-red-100 flex items-start gap-3">
                <span className="shrink-0 block mt-0.5">⚠️</span>
                <span>{error}</span>
              </div>
            )}
            
            {isLoading ? (
               <div className="flex items-center gap-3 text-blue-600 font-bold mb-4">
                 <div className="w-5 h-5 border-2 border-blue-600/30 border-t-blue-600 rounded-full animate-spin"></div>
                 Authenticating...
               </div>
            ) : (
                <div>
                  <label htmlFor="phoneNumber" className="block text-sm font-bold text-gray-700 mb-2">
                    Phone Number
                  </label>
                  <div className="relative mb-6">
                    <div className="absolute inset-y-0 left-0 flex items-center pl-4 pointer-events-none">
                      <span className="text-gray-500 font-bold">+91</span>
                    </div>
                    <input
                      id="phoneNumber"
                      type="tel"
                      placeholder="98765 43210"
                      value={phoneNumber}
                      onChange={(e) => setPhoneNumber(e.target.value)}
                      className="w-full pl-14 pr-4 py-4 bg-gray-50 border border-gray-200 rounded-xl focus:bg-white focus:border-blue-600 focus:ring-4 focus:ring-blue-600/10 outline-none transition-all font-semibold text-gray-900 placeholder-gray-400 text-lg"
                    />
                  </div>
                  <button
                    type="submit"
                    disabled={!scriptLoaded}
                    className="w-full py-4 px-6 bg-blue-600 hover:bg-blue-700 text-white font-bold rounded-xl shadow-lg shadow-blue-600/30 focus:ring-4 focus:ring-blue-600/50 transition-all disabled:opacity-70 flex justify-center items-center gap-2"
                  >
                    {!scriptLoaded ? 'Loading Security...' : 'Send OTP via MSG91'}
                  </button>
                </div>
            )}
          </form>

          <div className="mt-6 text-center">
            <p className="text-sm text-gray-600 font-medium">
              Don't have an account?{' '}
              <button 
                type="button"
                onClick={() => navigate('/register')}
                className="text-blue-600 font-bold hover:underline transition-all"
              >
                Register Here
              </button>
            </p>
          </div>
        </div>
      </div>

      {/* Right Column - Premium Graphic */}
      <div className="hidden lg:flex w-1/2 bg-[#0B1120] relative items-center justify-center p-12 overflow-hidden">
        
        {/* Dynamic Background Elements */}
        <div className="absolute top-0 right-0 w-full h-full bg-gradient-to-bl from-blue-900/40 via-transparent to-transparent"></div>
        <div className="absolute -bottom-32 -left-32 w-96 h-96 bg-blue-600/30 rounded-full blur-[100px]"></div>
        <div className="absolute top-1/4 right-1/4 w-64 h-64 bg-indigo-600/20 rounded-full blur-[80px]"></div>
        
        {/* Abstract Illustration Pattern */}
        <div className="absolute inset-0 opacity-10" style={{ backgroundImage: 'radial-gradient(circle at 2px 2px, white 1px, transparent 0)', backgroundSize: '32px 32px' }}></div>

        <div className="relative z-10 max-w-lg text-white">
          <div className="mb-10">
            <span className="px-3 py-1 bg-blue-600/20 text-blue-400 text-xs font-bold rounded-full uppercase tracking-wider mb-6 inline-block">Marketable Academy</span>
            <h2 className="text-4xl lg:text-5xl font-black leading-tight mb-6">Master the skills that matter.</h2>
            <p className="text-gray-400 text-lg font-medium leading-relaxed mb-10">
              Access world-class curriculum, structured monthly programs, and earn your certificate of completion.
            </p>
          </div>

          <div className="space-y-6">
            <div className="flex items-center gap-4 p-4 rounded-2xl bg-white/5 border border-white/10 backdrop-blur-sm transition-transform hover:-translate-y-1">
              <div className="w-12 h-12 rounded-xl bg-blue-500/20 flex items-center justify-center text-blue-400 shrink-0">
                <BookOpen className="w-6 h-6" />
              </div>
              <div>
                <h3 className="font-bold text-white mb-1">Structured Curriculum</h3>
                <p className="text-sm text-gray-400">Step-by-step video modules designed for mastery.</p>
              </div>
            </div>

            <div className="flex items-center gap-4 p-4 rounded-2xl bg-white/5 border border-white/10 backdrop-blur-sm transition-transform hover:-translate-y-1">
              <div className="w-12 h-12 rounded-xl bg-emerald-500/20 flex items-center justify-center text-emerald-400 shrink-0">
                <Award className="w-6 h-6" />
              </div>
              <div>
                <h3 className="font-bold text-white mb-1">Verifiable Certificates</h3>
                <p className="text-sm text-gray-400">Earn recognized credentials upon completion.</p>
              </div>
            </div>

            <div className="flex items-center gap-4 p-4 rounded-2xl bg-white/5 border border-white/10 backdrop-blur-sm transition-transform hover:-translate-y-1">
              <div className="w-12 h-12 rounded-xl bg-purple-500/20 flex items-center justify-center text-purple-400 shrink-0">
                <Users className="w-6 h-6" />
              </div>
              <div>
                <h3 className="font-bold text-white mb-1">Elite Community</h3>
                <p className="text-sm text-gray-400">Join thousands of ambitious learners globally.</p>
              </div>
            </div>
          </div>
        </div>
      </div>
    </div>
  );
}
