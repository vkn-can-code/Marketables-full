import React, { useEffect } from 'react';
import { motion } from 'framer-motion';
import { CheckCircle2 } from 'lucide-react';

const PaymentSuccess = () => {
  useEffect(() => {
    // Attempt to deep-link back to the mobile app
    // e.g., window.location.href = 'marketables://payment-success';
    const timer = setTimeout(() => {
      window.location.href = 'marketables://payment-success';
    }, 2000);

    return () => clearTimeout(timer);
  }, []);

  return (
    <div className="min-h-screen bg-[#0a0a0a] flex items-center justify-center p-4">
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
        
        <h1 className="text-3xl font-bold text-white mb-3">Payment Successful!</h1>
        <p className="text-gray-400 mb-8">
          Your account has been upgraded. You are being redirected back to the app...
        </p>

        <a 
          href="marketables://payment-success"
          className="inline-block px-8 py-3 rounded-full bg-white/10 text-white font-medium hover:bg-white/20 transition-colors"
        >
          Return to App Manually
        </a>
      </motion.div>
    </div>
  );
};

export default PaymentSuccess;
