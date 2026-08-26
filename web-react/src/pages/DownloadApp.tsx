import React from 'react';
import { motion } from 'framer-motion';
import { Smartphone, CheckCircle, Apple, Play } from 'lucide-react';
import { useNavigate } from 'react-router-dom';

const DownloadApp = () => {
  const navigate = useNavigate();

  return (
    <div className="min-h-screen bg-gray-50 flex items-center justify-center p-4 selection:bg-brand-yellow selection:text-brand-darkest font-sans">
      <motion.div 
        initial={{ opacity: 0, y: 20 }}
        animate={{ opacity: 1, y: 0 }}
        className="max-w-xl w-full bg-white rounded-3xl border border-brand-border p-10 shadow-2xl relative text-center"
      >
        <div className="w-20 h-20 mx-auto bg-brand-yellow/10 rounded-full flex items-center justify-center mb-6">
          <CheckCircle className="text-brand-yellow" size={40} />
        </div>
        
        <h1 className="text-3xl font-bold text-brand-secondary mb-4">Payment Successful!</h1>
        <p className="text-gray-500 mb-8 text-lg">
          Welcome to Marketable. Your account is now active and ready. To start learning, please download our mobile application.
        </p>

        <div className="bg-gray-50 p-6 rounded-2xl border border-brand-border mb-8 flex flex-col items-center">
          <Smartphone className="text-gray-500 mb-4" size={32} />
          <h2 className="text-xl font-bold text-brand-secondary mb-2">Available on iOS & Android</h2>
          <p className="text-sm text-gray-500 mb-6 max-w-sm">
            Our platform is fully optimized for mobile learning. Download the app to access your premium modules, community features, and live alerts.
          </p>
          
          <div className="flex flex-col sm:flex-row gap-4 w-full justify-center">
            <button className="flex items-center justify-center gap-3 bg-white text-black px-6 py-3 rounded-xl font-bold hover:bg-gray-200 transition-colors">
              <Apple size={24} />
              <div className="text-left">
                <div className="text-[10px] uppercase tracking-wider font-semibold">Download on the</div>
                <div className="text-sm leading-tight">App Store</div>
              </div>
            </button>
            <button className="flex items-center justify-center gap-3 bg-white text-black px-6 py-3 rounded-xl font-bold hover:bg-gray-200 transition-colors">
              <Play size={24} />
              <div className="text-left">
                <div className="text-[10px] uppercase tracking-wider font-semibold">GET IT ON</div>
                <div className="text-sm leading-tight">Google Play</div>
              </div>
            </button>
          </div>
        </div>
        
        <button 
          onClick={() => navigate('/')}
          className="text-brand-yellow font-semibold hover:text-yellow-500 transition-colors"
        >
          Return to Home
        </button>
      </motion.div>
    </div>
  );
};

export default DownloadApp;
