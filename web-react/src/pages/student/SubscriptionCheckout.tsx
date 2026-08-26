import React, { useState } from 'react';
import { ShieldCheck, Zap, Lock, CheckCircle2 } from 'lucide-react';

export default function SubscriptionCheckout() {
  const [loading, setLoading] = useState(false);
  const [success, setSuccess] = useState(false);

  const handlePayment = async () => {
    setLoading(true);
    // Simulate Razorpay/Stripe checkout
    setTimeout(() => {
      setLoading(false);
      setSuccess(true);
      // In real scenario, backend webhook activates subscription
      // We'd also update the token or fetch profile again
    }, 2000);
  };

  if (success) {
    return (
      <div className="h-full flex items-center justify-center p-8">
        <div className="max-w-md w-full bg-green-500/10 border border-green-500/30 rounded-3xl p-10 text-center shadow-[0_0_40px_rgba(34,197,94,0.15)]">
          <div className="w-20 h-20 bg-green-500/20 rounded-full flex items-center justify-center mx-auto mb-6">
            <CheckCircle2 className="w-10 h-10 text-green-500" />
          </div>
          <h2 className="text-3xl font-black text-brand-secondary mb-4">Payment Successful!</h2>
          <p className="text-green-400 mb-8">Your premium membership is now active. You have full access to all course materials.</p>
          <button onClick={() => window.location.href = '/student/dashboard'} className="bg-green-500 hover:bg-green-600 text-brand-secondary px-8 py-4 rounded-xl font-bold transition-all w-full shadow-lg shadow-green-500/20">
            Go to Dashboard
          </button>
        </div>
      </div>
    );
  }

  return (
    <div className="h-full flex items-center justify-center p-8 bg-[#0d0d0d]">
      <div className="max-w-md w-full bg-white rounded-3xl border border-brand-border p-8 shadow-2xl relative overflow-hidden">
        {/* Aesthetic glow */}
        <div className="absolute top-0 right-0 w-32 h-32 bg-brand-primary rounded-full blur-[80px] opacity-20 translate-x-1/2 -translate-y-1/2"></div>
        <div className="absolute top-0 inset-x-0 h-1 bg-gradient-to-r from-transparent via-[#E2F835] to-transparent" />
        
        <div className="text-center mb-8 relative z-10">
          <div className="w-16 h-16 mx-auto bg-brand-primary rounded-2xl flex items-center justify-center mb-6 shadow-[0_0_20px_rgba(226,248,53,0.3)]">
            <Zap className="text-brand-secondary" size={32} />
          </div>
          <h1 className="text-3xl font-black text-brand-secondary mb-2 tracking-tight">Marketable Pro</h1>
          <p className="text-gray-500 font-medium">Unlock full access to the complete curriculum.</p>
        </div>

        <div className="space-y-4 mb-8 relative z-10">
          {[
            'Complete Course Access', 
            'Download-Proof Secure Streaming', 
            
            'Direct Support & Mentorship'
          ].map((feature, i) => (
            <div key={i} className="flex items-center space-x-4 p-3 rounded-xl bg-brand-light border border-brand-border hover:border-brand-border transition-colors">
              <div className="bg-brand-primary/20 p-2 rounded-lg">
                <ShieldCheck size={18} className="text-brand-primary" />
              </div>
              <span className="text-gray-300 font-medium">{feature}</span>
            </div>
          ))}
        </div>

        <div className="p-5 bg-black rounded-2xl border border-brand-border mb-8 flex justify-between items-center relative z-10">
          <span className="text-gray-500 font-medium">Total Amount</span>
          <span className="text-3xl font-black text-brand-secondary tracking-tight">₹4,999</span>
        </div>

        <button 
          onClick={handlePayment}
          disabled={loading}
          className="w-full py-4 rounded-xl bg-brand-primary text-white font-black text-lg hover:bg-[#d0e52b] transition-all shadow-[0_0_20px_rgba(226,248,53,0.2)] flex items-center justify-center space-x-2 disabled:opacity-50 relative z-10"
        >
          {loading ? (
            <div className="w-6 h-6 border-4 border-[#0B132B]/30 border-t-[#0B132B] rounded-full animate-spin" />
          ) : (
            <>
              <Lock size={20} />
              <span>Pay Securely</span>
            </>
          )}
        </button>
        
        <p className="text-center text-xs text-gray-500 font-medium mt-6 relative z-10">
          Secured by Razorpay. 100% encrypted transaction.
        </p>
      </div>
    </div>
  );
}
