import React, { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { ArrowLeft, BookOpen, Award, Users, Camera } from 'lucide-react';
import { FaceScanner } from '../components/FaceScanner';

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
  
  // Face Enrollment State
  const [needsEnrollment, setNeedsEnrollment] = useState(false);
  const [tempUserToken, setTempUserToken] = useState<string | null>(null);

  const navigate = useNavigate();

  const finalizeLogin = (token: string, user: any) => {
    localStorage.setItem('token', token);
    localStorage.setItem('user', JSON.stringify(user));
    const roleStr = user?.role?.toLowerCase();
    const parsedRole = roleStr === 'student' ? 'student' : (roleStr === 'admin' || roleStr === 'superadmin' ? 'admin' : 'student');
    onLogin(parsedRole as 'admin' | 'faculty' | 'student');
  };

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

      if (!data.user.isFaceEnrolled) {
        setTempUserToken(data.token);
        setNeedsEnrollment(true);
        setIsLoading(false);
        return;
      }

      finalizeLogin(data.token, data.user);
    } catch (err: any) {
      setError(err.message);
      setIsLoading(false);
    }
  };

  const handleFaceEnroll = async (images: string[]) => {
    setIsLoading(true);
    setError('');
    try {
      for (let i = 0; i < images.length; i++) {
        let blob: Blob;
        try {
          const resBlob = await fetch(images[i]);
          blob = await resBlob.blob();
        } catch { continue; }

        const formData = new FormData();
        formData.append('image', blob, `face_${i}.jpg`);
        const res = await fetch('/api/auth/face/enroll', {
          method: 'POST',
          headers: { 'Authorization': `Bearer ${tempUserToken}` },
          body: formData
        });
        if (!res.ok) {
          const data = await res.json();
          if (i === 0) throw new Error(data.error || 'Face enrollment failed');
        }
      }

      const userRes = await fetch('/api/auth/validate-session', {
          headers: { 'Authorization': `Bearer ${tempUserToken}` }
      });
      const userData = await userRes.json();
      finalizeLogin(tempUserToken as string, userData.user);
    } catch (err: any) {
      setError(err.message);
    } finally {
      setIsLoading(false);
    }
  };

  if (needsEnrollment) {
    return (
      <div className="min-h-screen flex items-center justify-center bg-gray-50">
        <div className="max-w-md w-full bg-white p-8 rounded-xl shadow-lg text-center">
          <Camera className="w-16 h-16 text-blue-600 mx-auto mb-4" />
          <h2 className="text-2xl font-bold mb-2">Face Registration Required</h2>
          <p className="text-gray-600 mb-6">For your security, please register your face to complete the account creation.</p>
          <FaceScanner onCapture={handleFaceEnroll} isLoading={isLoading} buttonText="Register Face" mode="enroll" />
          {error && <div className="mt-4 p-3 bg-red-100 text-red-700 rounded-lg">{error}</div>}
        </div>
      </div>
    );
  }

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
                    <span className="absolute left-4 top-1/2 -translate-y-1/2 text-gray-500 font-semibold text-lg">+91</span>
                    <input
                      type="tel"
                      placeholder="9999999999"
                      value={phoneNumber}
                      onChange={(e) => setPhoneNumber(e.target.value)}
                      className="w-full pl-16 pr-4 py-4 bg-gray-50 border border-gray-200 rounded-xl focus:bg-white focus:border-blue-600 focus:ring-4 focus:ring-blue-600/10 outline-none transition-all font-semibold text-gray-900 placeholder-gray-400 text-lg tracking-wide"
                    />
                  </div>
                </div>

                <button
                  type="submit"
                  disabled={isLoading}
                  className="w-full bg-blue-600 hover:bg-blue-700 text-white font-bold py-4 px-8 rounded-xl transition-all transform hover:scale-[1.02] active:scale-[0.98] shadow-xl shadow-blue-600/20 disabled:opacity-50 mt-4 text-lg"
                >
                  {isLoading ? 'Sending OTP...' : 'Continue'}
                </button>
              </div>
            ) : (
              <div className="space-y-6">
                <div>
                  <label className="block text-sm font-bold text-gray-700 mb-2">Enter Verification Code</label>
                  <p className="text-sm text-gray-500 mb-4 font-medium">We sent a code to <span className="text-gray-900 font-bold">+91 {phoneNumber}</span></p>
                  <input
                    type="text"
                    placeholder="• • • •"
                    value={otp}
                    onChange={(e) => setOtp(e.target.value)}
                    className="w-full px-4 py-4 bg-gray-50 border border-gray-200 rounded-xl focus:bg-white focus:border-blue-600 focus:ring-4 focus:ring-blue-600/10 outline-none transition-all font-bold text-center text-gray-900 text-2xl tracking-widest placeholder-gray-300"
                  />
                </div>
                <div className="flex gap-4">
                  <button
                    type="button"
                    onClick={() => setStep('details')}
                    className="flex-1 bg-white border-2 border-gray-200 text-gray-700 hover:border-gray-300 hover:bg-gray-50 font-bold py-4 px-6 rounded-xl transition-all"
                  >
                    Back
                  </button>
                  <button
                    type="submit"
                    disabled={isLoading}
                    className="flex-[2] bg-blue-600 hover:bg-blue-700 text-white font-bold py-4 px-6 rounded-xl transition-all shadow-xl shadow-blue-600/20 disabled:opacity-50"
                  >
                    {isLoading ? 'Verifying...' : 'Create Account'}
                  </button>
                </div>
              </div>
            )}
          </form>

          <p className="mt-8 text-center text-sm font-medium text-gray-500">
            Already have an account?{' '}
            <button onClick={() => navigate('/login')} className="text-blue-600 hover:text-blue-700 font-bold hover:underline">
              Sign in
            </button>
          </p>
        </div>
      </div>

      <div className="hidden lg:flex w-1/2 bg-blue-600 relative flex-col justify-between p-12">
        <div className="absolute inset-0 bg-[url('https://images.unsplash.com/photo-1522202176988-66273c2fd55f?auto=format&fit=crop&q=80')] bg-cover bg-center opacity-20 mix-blend-overlay"></div>
        <div className="absolute inset-0 bg-gradient-to-br from-blue-600/90 to-indigo-900/90"></div>
        
        <div className="relative z-10 text-white/80 font-medium">
          Powered by Mentur
        </div>

        <div className="relative z-10 text-white">
          <h2 className="text-5xl font-extrabold mb-6 leading-tight">Join thousands of successful traders.</h2>
          <p className="text-blue-100 text-xl font-medium mb-12 max-w-lg leading-relaxed">
            Get access to premium courses, live market analysis, and a community of expert traders.
          </p>

          <div className="space-y-6">
            {[
              { icon: BookOpen, title: 'Expert-Led Courses', desc: 'Learn from seasoned market professionals' },
              { icon: Award, title: 'Verified Certification', desc: 'Earn certificates upon completion' },
              { icon: Users, title: 'Live Community', desc: 'Trade alongside experienced mentors' }
            ].map((feature, i) => (
              <div key={i} className="flex items-center gap-6 bg-white/10 p-5 rounded-2xl backdrop-blur-sm border border-white/10 hover:bg-white/20 transition-colors">
                <div className="w-14 h-14 bg-white/20 rounded-xl flex items-center justify-center shrink-0 shadow-inner">
                  <feature.icon className="w-7 h-7 text-white" />
                </div>
                <div>
                  <h3 className="font-bold text-lg text-white mb-1">{feature.title}</h3>
                  <p className="text-blue-100 font-medium text-sm">{feature.desc}</p>
                </div>
              </div>
            ))}
          </div>
        </div>
      </div>

    </div>
  );
}
