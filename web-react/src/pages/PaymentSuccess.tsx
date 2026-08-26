import React from 'react';
import { motion } from 'framer-motion';
import { CheckCircle2 } from 'lucide-react';
import { useNavigate } from 'react-router-dom';

const PaymentSuccess = () => {
  const navigate = useNavigate();

  const handleReturn = () => {
    const isMobile = /iPhone|iPad|iPod|Android/i.test(navigator.userAgent);
    if (isMobile) {
      window.location.assign('marketable://payment/success');
    } else {
      navigate('/student');
    }
  };
  // Automatic redirection to custom schemes without user gestures is often blocked by browsers.
  // We rely on the user clicking the "Return to App Manually" button instead.

  return (
    <div className="min-h-screen bg-white flex items-center justify-center p-4">
      <motion.div 
        initial={{ opacity: 0, scale: 0.9 }}
        animate={{ opacity: 1, scale: 1 }}
        className="text-center max-w-sm"
      >
        <motion.div
          initial={{ scale: 0 }}
          animate={{ scale: 1 }}
          transition={{ type: 'spring', damping: 12, delay: 0.2 }}
          className="w-24 h-24 mx-auto bg-emerald-500/20 rounded-full flex items-center justify-center mb-6"
        >
          <CheckCircle2 size={48} className="text-emerald-500" />
        </motion.div>
        
        <h1 className="text-3xl font-bold text-brand-secondary mb-3">Payment Successful!</h1>
        <p className="text-gray-500 mb-8">
          Your account has been upgraded. You are being redirected back to the app...
        </p>

        <button 
          onClick={handleReturn}
          className="inline-block px-8 py-3 rounded-full bg-brand-primary text-white font-medium hover:bg-blue-700 transition-colors cursor-pointer"
        >
          Continue to Dashboard
        </button>
      </motion.div>
    </div>
  );
};

export default PaymentSuccess;
