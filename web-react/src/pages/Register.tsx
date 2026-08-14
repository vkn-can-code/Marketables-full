import React, { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { ArrowLeft, BookOpen, Award, Users } from 'lucide-react';

interface RegisterProps {
  onLogin: (role: 'admin' | 'faculty' | 'student') => void;
}

export default function Register({ onLogin }: RegisterProps) {
  const [name, setName] = useState('');
  const [email, setEmail] = useState('');
  const [phoneNumber, setPhoneNumber] = useState('');
  const [otp, setOtp] = useState('');
  const [step, setStep] = useState<'details' | 'otp'>('details');
  const [error, setError] = useState('');
  const [isLoading, setIsLoading] = useState(false);
  const navigate = useNavigate();

  const handleSendOtp = async (e: React.FormEvent) => {
    e.preventDefault();
    
    if (!name.trim() || !email.trim()) {
      setError('Name and Email are required');
      return;
    }

    const digitsOnly = phoneNumber.replace(/\D/g, '');
    const tenDigitNumber = digitsOnly.slice(-10);
    
    if (tenDigitNumber.length !== 10) {
      setError('Please enter a valid 10-digit phone number');
      return;
    }

    const formattedPhone = `+91${tenDigitNumber}`;
    setIsLoading(true);
    setError('');
    
    try {
      const res = await fetch('/api/auth/send-otp', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ phoneNumber: formattedPhone })
      });

      const data = await res.json();
      if (!res.ok) throw new Error(data.error || 'Failed to send OTP');
      
      setStep('otp');
    } catch (err: any) {
      setError(err.message);
    } finally {
      setIsLoading(false);
    }
  };

  const handleVerifyOtp = async (e: React.FormEvent) => {
    e.preventDefault();
    if (otp.length < 4) {
      setError('Please enter a valid OTP');
      return;
    }

    const digitsOnly = phoneNumber.replace(/\D/g, '');
    const formattedPhone = `+91${digitsOnly.slice(-10)}`;
    setIsLoading(true);
    setError('');

    try {
      const deviceId = localStorage.getItem('deviceId') || 'web-' + crypto.randomUUID();
      localStorage.setItem('deviceId', deviceId);

      const res = await fetch('/api/auth/verify-otp', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ 
          phoneNumber: formattedPhone, 
          otp, 
          deviceId, 
          name, 
          email, 
          isRegister: true 
        })
      });

      const data = await res.json();
      if (!res.ok) throw new Error(data.error || 'Registration failed');

      const roleStr = data.user.role?.toLowerCase();
      localStorage.setItem('token', data.token);
      localStorage.setItem('user', JSON.stringify(data.user));

      const parsedRole = roleStr === 'student' ? 'student' : (roleStr === 'admin' || roleStr === 'superadmin' ? 'admin' : 'student');
      onLogin(parsedRole as 'admin' | 'faculty' | 'student');
    } catch (err: any) {
      setError(err.message);
    } finally {
      setIsLoading(false);
    }
  };

  return (
    <div className="min-h-screen flex bg-white font-sans text-gray-900 overflow-hidden">
      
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
            <h1 className="text-4xl font-extrabold tracking-tight mb-3">Create an Account</h1>
            <p className="text-gray-500 font-medium text-lg">Start your learning journey today.</p>
          </div>

          <form onSubmit={step === 'details' ? handleSendOtp : handleVerifyOtp} className="space-y-6">
            {error && (
              <div className="bg-red-50 text-red-700 p-4 rounded-xl text-sm font-medium border border-red-100 flex items-start gap-3">
                <span className="shrink-0 block mt-0.5">⚠️</span>
                <span>{error}</span>
              </div>
            )}

            {step === 'details' ? (
              <div className="space-y-4">
                <div>
                  <label className="block text-sm font-bold text-gray-700 mb-2">Full Name</label>
                  <input
                    type="text"
                    placeholder="John Doe"
                    value={name}
                    onChange={(e) => setName(e.target.value)}
                    className="w-full px-4 py-4 bg-gray-50 border border-gray-200 rounded-xl focus:bg-white focus:border-blue-600 focus:ring-4 focus:ring-blue-600/10 outline-none transition-all font-semibold text-gray-900 placeholder-gray-400 text-lg"
                  />
                </div>
                <div>
                  <label className="block text-sm font-bold text-gray-700 mb-2">Email Address</label>
                  <input
                    type="email"
                    placeholder="john@example.com"
                    value={email}
                    onChange={(e) => setEmail(e.target.value)}
                    className="w-full px-4 py-4 bg-gray-50 border border-gray-200 rounded-xl focus:bg-white focus:border-blue-600 focus:ring-4 focus:ring-blue-600/10 outline-none transition-all font-semibold text-gray-900 placeholder-gray-400 text-lg"
                  />
                </div>
                <div>
                  <label className="block text-sm font-bold text-gray-700 mb-2">Phone Number</label>
                  <div className="relative">
                    <div className="absolute inset-y-0 left-0 flex items-center pl-4 pointer-events-none">
                      <span className="text-gray-500 font-bold">+91</span>
                    </div>
                    <input
                      type="tel"
                      placeholder="98765 43210"
                      value={phoneNumber}
                      onChange={(e) => setPhoneNumber(e.target.value)}
                      className="w-full pl-14 pr-4 py-4 bg-gray-50 border border-gray-200 rounded-xl focus:bg-white focus:border-blue-600 focus:ring-4 focus:ring-blue-600/10 outline-none transition-all font-semibold text-gray-900 placeholder-gray-400 text-lg"
                    />
                  </div>
                </div>
              </div>
            ) : (
              <div>
                <label className="block text-sm font-bold text-gray-700 mb-2">Enter OTP</label>
                <input
                  type="text"
                  placeholder="Enter 4-6 digit OTP"
                  value={otp}
                  onChange={(e) => setOtp(e.target.value)}
                  className="w-full px-4 py-4 bg-gray-50 border border-gray-200 rounded-xl focus:bg-white focus:border-blue-600 focus:ring-4 focus:ring-blue-600/10 outline-none transition-all font-semibold text-gray-900 placeholder-gray-400 text-lg text-center tracking-widest"
                />
                <button type="button" onClick={() => setStep('details')} className="mt-2 text-sm text-blue-600 font-semibold hover:underline">
                  Edit Details
                </button>
              </div>
            )}
            
            <button
              type="submit"
              disabled={isLoading}
              className="w-full py-4 px-6 bg-blue-600 hover:bg-blue-700 text-white font-bold rounded-xl shadow-lg shadow-blue-600/30 focus:ring-4 focus:ring-blue-600/50 transition-all disabled:opacity-70 flex justify-center items-center gap-2"
            >
              {isLoading ? (
                <>
                  <div className="w-5 h-5 border-2 border-white/30 border-t-white rounded-full animate-spin"></div>
                  {step === 'details' ? 'Sending OTP...' : 'Verifying...'}
                </>
              ) : (
                step === 'details' ? 'Send OTP' : 'Verify & Register'
              )}
            </button>
          </form>

          <div className="mt-6 text-center">
            <p className="text-sm text-gray-600 font-medium">
              Already have an account?{' '}
              <button 
                type="button"
                onClick={() => navigate('/login')}
                className="text-blue-600 font-bold hover:underline transition-all"
              >
                Sign In Here
              </button>
            </p>
          </div>
        </div>
      </div>

      <div className="hidden lg:flex w-1/2 bg-[#0B1120] relative items-center justify-center p-12 overflow-hidden">
        <div className="absolute top-0 right-0 w-full h-full bg-gradient-to-bl from-blue-900/40 via-transparent to-transparent"></div>
        <div className="absolute -bottom-32 -left-32 w-96 h-96 bg-blue-600/30 rounded-full blur-[100px]"></div>
        <div className="absolute top-1/4 right-1/4 w-64 h-64 bg-indigo-600/20 rounded-full blur-[80px]"></div>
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
