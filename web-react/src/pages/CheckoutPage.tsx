import React, { useState, useEffect } from 'react';
import { useParams, useNavigate } from 'react-router-dom';
import { motion } from 'framer-motion';
import { ShieldCheck, Zap, Lock } from 'lucide-react';
import { studentApi, publicApi } from '../services/api';

const CheckoutPage = () => {
  const { programId } = useParams();
  const navigate = useNavigate();
  const [loading, setLoading] = useState(false);
  const [program, setProgram] = useState<any>(null);
  const [dynamicPrice, setDynamicPrice] = useState<number>(4999);

  useEffect(() => {
    // Check authentication
    const searchParams = new URLSearchParams(window.location.search);
    const urlToken = searchParams.get('token');
    
    if (urlToken) {
      localStorage.setItem('token', urlToken);
      // We also need a dummy user object so it doesn't crash on prefill, though Flutter app might not provide it
      if (!localStorage.getItem('user')) {
        localStorage.setItem('user', JSON.stringify({ role: 'student', fullName: 'Student' }));
      }
    }

    const token = localStorage.getItem('token');
    if (!token) {
      sessionStorage.setItem('redirectUrl', `/checkout/${programId}`);
      navigate(`/login`);
      return;
    }

    // Fetch dynamic price
    publicApi.getPricing().then(pricing => {
      if (pricing?.premiumTier?.price) {
        setDynamicPrice(Number(pricing.premiumTier.price));
      }
    }).catch(console.error);

    // Fetch program details
    studentApi.getPrograms().then(data => {
      const p = data.find((x: any) => x.id === programId);
      if (p) setProgram(p);
    }).catch(err => {
      console.error(err);
      if (err?.response?.status === 401) {
        sessionStorage.setItem('redirectUrl', `/checkout/${programId}`);
        navigate(`/login`);
      }
    });
  }, [programId, navigate]);

  const handlePayment = async () => {
    if (!programId) return;
    setLoading(true);
    
    try {
      // 1. Create order on the backend
      const { order, razorpayKeyId } = await studentApi.createOrder(programId);
      
      // 2. Configure Razorpay options
      const options = {
        key: razorpayKeyId, // Enter the Key ID generated from the Dashboard
        amount: order.amount, // Amount is in currency subunits. Default currency is INR. Hence, 50000 refers to 50000 paise
        currency: order.currency,
        name: 'The Marketable Store',
        description: `Purchase Program: ${program?.title || 'Course'}`,
        order_id: order.id, // This is a sample Order ID. Pass the `id` obtained in the response of Step 1
        handler: function (response: any) {
          // You might want to verify signature here, but we rely on webhook for actual fulfillment
          console.log(response.razorpay_payment_id);
          console.log(response.razorpay_order_id);
          console.log(response.razorpay_signature);
          navigate('/payment-success');
        },
        prefill: {
          name: JSON.parse(localStorage.getItem('user') || '{}').fullName || '',
          email: JSON.parse(localStorage.getItem('user') || '{}').email || '',
          contact: JSON.parse(localStorage.getItem('user') || '{}').phoneNumber || ''
        },
        theme: {
          color: '#0B2163'
        }
      };

      // 3. Open Razorpay checkout
      const rzp = new (window as any).Razorpay(options);
      rzp.on('payment.failed', function (response: any) {
        console.error('Payment failed:', response.error);
        alert(`Payment failed: ${response.error.description}`);
      });
      rzp.open();
      
    } catch (err) {
      console.error('Payment initiation failed', err);
      alert('Failed to initiate payment. Please try again.');
    } finally {
      setLoading(false);
    }
  };

  return (
    <div className="min-h-screen bg-gray-50 flex items-center justify-center p-4 selection:bg-brand-yellow selection:text-brand-darkest font-sans">
      <motion.div 
        initial={{ opacity: 0, scale: 0.95 }}
        animate={{ opacity: 1, scale: 1 }}
        className="max-w-md w-full bg-white rounded-3xl border border-brand-border p-8 shadow-2xl relative overflow-hidden"
      >
        <div className="absolute top-0 inset-x-0 h-1 bg-brand-yellow" />
        
        <div className="text-center mb-8">
          <div className="w-16 h-16 mx-auto bg-brand-yellow rounded-2xl flex items-center justify-center mb-4 shadow-[0_0_20px_rgba(255,186,0,0.3)]">
            <Zap className="text-brand-darkest" size={32} />
          </div>
          <h1 className="text-3xl font-bold text-brand-secondary mb-2">{program ? `${program.monthName} ${program.year} Program` : 'Loading...'}</h1>
          <p className="text-gray-500">Unlock full access to {program?.title || 'the program'} for {program?.accessDays || 90} days.</p>
        </div>

        <div className="space-y-4 mb-8">
          {['Complete Course Access', 'Download-Proof Secure Streaming', 'Checkpoint Quizzes & Certification', 'Hardware Device Binding for Security'].map((feature, i) => (
            <div key={i} className="flex items-center space-x-3">
              <div className="bg-brand-yellow/10 p-1 rounded-full">
                <ShieldCheck size={16} className="text-brand-yellow" />
              </div>
              <span className="text-gray-300 text-sm">{feature}</span>
            </div>
          ))}
        </div>

        <div className="p-4 bg-gray-50 rounded-2xl border border-brand-border mb-8 flex justify-between items-center shadow-inner">
          <span className="text-gray-500 font-medium">Total Amount</span>
          <span className="text-2xl font-bold text-brand-secondary">₹{dynamicPrice}</span>
        </div>

        <button 
          onClick={handlePayment}
          disabled={loading}
          className="w-full py-4 rounded-xl bg-brand-yellow text-brand-darkest font-bold text-lg hover:bg-yellow-500 transition-all active:scale-95 shadow-[0_0_15px_rgba(255,186,0,0.3)] flex items-center justify-center space-x-2 disabled:opacity-70"
        >
          {loading ? (
            <div className="w-6 h-6 border-2 border-brand-darkest/30 border-t-brand-darkest rounded-full animate-spin" />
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
