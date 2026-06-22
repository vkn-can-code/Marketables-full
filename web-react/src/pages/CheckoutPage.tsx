import React, { useState } from 'react';
import { useParams, useNavigate } from 'react-router-dom';
import { motion } from 'framer-motion';
import { ShieldCheck, Zap, Lock } from 'lucide-react';

const CheckoutPage = () => {
  const { userId } = useParams();
  const navigate = useNavigate();
  const [loading, setLoading] = useState(false);

  const handlePayment = async () => {
    setLoading(true);
    // In a real app, you would:
    // 1. Fetch Razorpay order from backend
    // 2. Open Razorpay checkout modal
    // 3. On success, verify payment via backend
    // 4. Redirect to PaymentSuccess
    
    setTimeout(() => {
      setLoading(false);
      navigate('/payment-success');
    }, 2000);
  };

  return (
    <div className="min-h-screen bg-brand-navy flex items-center justify-center p-4">
      <motion.div 
        initial={{ opacity: 0, scale: 0.95 }}
        animate={{ opacity: 1, scale: 1 }}
        className="max-w-md w-full bg-brand-navy rounded-3xl border border-white/10 p-8 shadow-2xl relative overflow-hidden"
      >
        <div className="absolute top-0 inset-x-0 h-1 bg-brand-lime" />
        
        <div className="text-center mb-8">
          <div className="w-16 h-16 mx-auto bg-brand-lime rounded-2xl flex items-center justify-center mb-4 shadow-lg shadow-brand-lime/20">
            <Zap className="text-brand-navy" size={32} />
          </div>
          <h1 className="text-3xl font-bold text-white mb-2">TraderPro Premium</h1>
          <p className="text-gray-400">Unlock full access to all trading modules and exclusive strategies.</p>
        </div>

        <div className="space-y-4 mb-8">
          {['Complete Course Access', 'Download-Proof Secure Streaming', 'Checkpoint Quizzes & Certification', 'Hardware Device Binding for Security'].map((feature, i) => (
            <div key={i} className="flex items-center space-x-3">
              <div className="bg-brand-lime/20 p-1 rounded-full">
                <ShieldCheck size={16} className="text-brand-lime" />
              </div>
              <span className="text-gray-300 text-sm">{feature}</span>
            </div>
          ))}
        </div>

        <div className="p-4 bg-black/50 rounded-2xl border border-white/5 mb-8 flex justify-between items-center">
          <span className="text-gray-400 font-medium">Total Amount</span>
          <span className="text-2xl font-bold text-white">₹4,999</span>
        </div>

        <button 
          onClick={handlePayment}
          disabled={loading}
          className="w-full py-4 rounded-xl bg-brand-lime text-brand-navy font-bold text-lg hover:bg-[#dfff00] transition-all active:scale-95 shadow-lg shadow-brand-lime/25 flex items-center justify-center space-x-2"
        >
          {loading ? (
            <div className="w-6 h-6 border-2 border-brand-navy/30 border-t-brand-navy rounded-full animate-spin" />
          ) : (
            <>
              <Lock size={20} />
              <span>Pay Securely</span>
            </>
          )}
        </button>
        
        <p className="text-center text-xs text-gray-500 mt-6">
          Secured by Razorpay. 100% encrypted transaction.
        </p>
      </motion.div>
    </div>
  );
};

export default CheckoutPage;
