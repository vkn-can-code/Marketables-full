import React, { useEffect, useState } from 'react';
import { useNavigate, useOutletContext } from 'react-router-dom';
import { TrendingUp, Star, ArrowRight, CheckCircle2 } from 'lucide-react';
import { motion } from 'framer-motion';
import { publicApi } from '../services/api';

interface TierConfig {
  title: string;
  price: string | number;
  currency?: string;
  priceSuffix?: string;
  badge?: string;
  subtitle: string;
  description: string;
  features: string[];
  buttonText: string;
  buttonLink: string;
}

interface PricingConfig {
  freeTier: TierConfig;
  premiumTier: TierConfig;
  sectionTitle: string;
  sectionSubtitle: string;
}

const defaultPricing: PricingConfig = {
  freeTier: {
    title: 'Free Explorer',
    price: 'Free',
    subtitle: '',
    description: 'Explore our platform and get access to limited introductory free modules.',
    features: ['Access to Free Modules', 'Community Support'],
    buttonText: 'Get Started',
    buttonLink: '/login',
  },
  premiumTier: {
    title: 'Program Access',
    price: 49,
    currency: '₹',
    priceSuffix: '/program',
    badge: 'Monthly Program',
    subtitle: 'Includes 90-Days Access',
    description: "Purchase access to a specific month's learning program. Complete it within 90 days to earn your certificate.",
    features: ['Full access to all Program Modules', 'Exclusive video content', 'Earn a Professional Certificate'],
    buttonText: 'Get Started',
    buttonLink: '/login',
  },
  sectionTitle: 'Invest in your career with Marketable',
  sectionSubtitle: 'Get 90 days of access to our intensive monthly learning programs.',
};

const fadeUpVariant = {
  hidden: { opacity: 0, y: 40 },
  visible: { opacity: 1, y: 0, transition: { duration: 0.8, ease: 'easeOut' as const } }
};

const staggerContainer = {
  hidden: { opacity: 0 },
  visible: {
    opacity: 1,
    transition: {
      staggerChildren: 0.15
    }
  }
};

export default function Landing() {
  const navigate = useNavigate();
  const { openEnquiry } = useOutletContext<{ openEnquiry: () => void }>();
  const [pricing, setPricing] = useState<PricingConfig>(defaultPricing);
  const [courses, setCourses] = useState<any[]>([]);

  useEffect(() => {
    publicApi.getPricing()
      .then(data => setPricing({ ...defaultPricing, ...data }))
      .catch(() => { /* use defaults */ });
      
    publicApi.getCourses()
      .then(data => setCourses(data))
      .catch(() => { /* do nothing */ });
  }, []);

  return (
    <div className="bg-[#F8FAFC] font-sans overflow-x-hidden">
      {/* Hero Section */}
      <section className="px-6 py-24 md:py-32 lg:px-24 bg-gradient-to-br from-[#0B1120] via-[#0F172A] to-[#1E293B] relative flex flex-col-reverse lg:flex-row items-center gap-16 rounded-b-[3rem] shadow-2xl z-20">
        <div className="absolute top-[-20%] left-[-10%] w-[60%] h-[60%] bg-blue-500/20 rounded-full blur-[140px] pointer-events-none"></div>
        <div className="absolute bottom-[-20%] right-[-10%] w-[50%] h-[50%] bg-indigo-500/20 rounded-full blur-[140px] pointer-events-none"></div>

        <motion.div 
          initial="hidden"
          animate="visible"
          variants={staggerContainer}
          className="flex-1 max-w-2xl text-center lg:text-left relative z-10"
        >
          <motion.div variants={fadeUpVariant} className="inline-flex items-center gap-2 px-5 py-2.5 rounded-full bg-white/5 border border-white/10 text-blue-400 font-bold text-sm mb-8 backdrop-blur-md shadow-lg">
            <span className="w-2.5 h-2.5 rounded-full bg-blue-400 animate-pulse"></span>
            Transform Your Future Today
          </motion.div>
          <motion.h1 variants={fadeUpVariant} className="text-5xl md:text-7xl font-black tracking-tight mb-8 text-white leading-[1.1]">
            Learn without <span className="text-transparent bg-clip-text bg-gradient-to-r from-blue-400 to-indigo-400">limits.</span>
          </motion.h1>
          <motion.p variants={fadeUpVariant} className="text-lg md:text-xl text-slate-300 mb-10 max-w-xl mx-auto lg:mx-0 font-medium leading-relaxed">
            Start, switch, or advance your career with premium courses, professional certificates, and immersive learning experiences.
          </motion.p>
          <motion.div variants={fadeUpVariant} className="flex flex-col sm:flex-row gap-5 justify-center lg:justify-start">
            <button 
              onClick={() => navigate('/login')}
              className="group bg-blue-600 text-white px-8 py-4 rounded-2xl font-bold text-lg shadow-[0_0_40px_rgba(37,99,235,0.4)] hover:bg-blue-500 hover:shadow-[0_0_60px_rgba(37,99,235,0.6)] transition-all flex items-center justify-center gap-2"
            >
              Start Learning Now
              <ArrowRight className="w-5 h-5 group-hover:translate-x-1 transition-transform" />
            </button>
            <button 
              onClick={() => navigate('/browse')}
              className="bg-white/5 backdrop-blur-md text-white border border-white/10 px-8 py-4 rounded-2xl font-bold text-lg hover:bg-white/10 transition-all flex items-center justify-center"
            >
              Explore Catalog
            </button>
          </motion.div>
        </motion.div>

        <motion.div 
          initial={{ opacity: 0, scale: 0.9, rotate: -2 }}
          animate={{ opacity: 1, scale: 1, rotate: 0 }}
          transition={{ duration: 1, ease: [0.22, 1, 0.36, 1] }}
          className="flex-1 flex justify-center lg:justify-end relative z-10 w-full"
        >
          <div className="relative w-full max-w-lg aspect-square rounded-[3rem] overflow-hidden shadow-2xl border border-white/10 bg-white/5 backdrop-blur-3xl p-2 transform transition-transform duration-700 hover:scale-105">
            <div className="absolute inset-0 bg-gradient-to-tr from-blue-500/20 to-transparent z-10 rounded-[3rem]"></div>
             <img 
               src="https://images.unsplash.com/photo-1522202176988-66273c2fd55f?q=80&w=1000&auto=format&fit=crop" 
               alt="Students learning together" 
               className="w-full h-full object-cover rounded-[2.5rem]"
             />
          </div>
        </motion.div>
      </section>

      {/* Course Cards Section */}
      <section className="py-24 px-6 lg:px-24 relative z-10">
        <motion.div 
          initial="hidden"
          whileInView="visible"
          viewport={{ once: true, margin: "-100px" }}
          variants={staggerContainer}
          className="max-w-7xl mx-auto"
        >
          <motion.div variants={fadeUpVariant} className="text-center mb-16">
            <h2 className="text-4xl md:text-5xl font-black mb-4 text-[#0B1120] tracking-tight">Trending Programs</h2>
            <p className="text-lg text-slate-500 max-w-2xl mx-auto">Discover our most popular certification programs designed to get you hired.</p>
          </motion.div>
          
          <div className="grid md:grid-cols-2 lg:grid-cols-4 gap-8">
            {(courses.length > 0 ? courses : []).map((course: any) => (
              <motion.div 
                variants={fadeUpVariant as any}
                key={course.id} 
                onClick={() => navigate(`/program/${course.id}`)} 
                className="bg-white rounded-[2rem] p-3 shadow-sm hover:shadow-2xl hover:-translate-y-2 transition-all duration-300 cursor-pointer flex flex-col group border border-slate-100"
              >
                <div className="h-48 rounded-[1.5rem] bg-slate-100 w-full relative overflow-hidden">
                  {course.thumbnail ? (
                    <img src={course.thumbnail} alt={course.title} className="w-full h-full object-cover group-hover:scale-105 transition-transform duration-700" />
                  ) : (
                    <div className="absolute inset-0 bg-gradient-to-br from-blue-100 to-indigo-50 flex items-center justify-center text-blue-300 font-bold">
                       Preview
                    </div>
                  )}
                  <div className="absolute top-3 right-3 bg-white/90 backdrop-blur-md px-3 py-1.5 rounded-xl text-xs font-black text-[#0B1120] shadow-sm">
                    {course.price > 0 ? `₹${course.price}` : 'Free'}
                  </div>
                </div>
                <div className="p-4 flex flex-col flex-1 mt-2">
                  <div className="flex items-center gap-2 mb-3">
                    <div className="w-7 h-7 rounded-lg bg-blue-50 flex items-center justify-center group-hover:bg-blue-600 transition-colors">
                      <TrendingUp className="text-blue-600 group-hover:text-white" size={14} />
                    </div>
                    <span className="text-[10px] text-blue-600 font-black tracking-widest uppercase">{course.level || 'Certificate'}</span>
                  </div>
                  <h3 className="font-bold text-[#0B1120] text-lg mb-2 line-clamp-2 leading-tight group-hover:text-blue-600 transition-colors">{course.title}</h3>
                  <p className="text-sm text-slate-500 mb-4 flex-1 line-clamp-2">{course.description}</p>
                  <div className="flex items-center gap-1 mt-auto pt-4 border-t border-slate-50">
                    <span className="font-bold text-sm text-[#0B1120]">{course.rating || 4.8}</span>
                    <Star className="text-yellow-400 fill-yellow-400" size={14} />
                    <span className="text-xs text-slate-400 ml-1 font-medium">({course.reviewsCount || '12.5k'})</span>
                  </div>
                </div>
              </motion.div>
            ))}
          </div>
        </motion.div>
      </section>

      {/* Pricing Section */}
      <section className="py-24 px-6 lg:px-24 bg-white rounded-t-[3rem] shadow-[0_-20px_40px_rgba(0,0,0,0.02)] relative z-20" id="pricing">
        <motion.div 
          initial="hidden"
          whileInView="visible"
          viewport={{ once: true, margin: "-100px" }}
          variants={staggerContainer}
          className="max-w-5xl mx-auto"
        >
          <motion.div variants={fadeUpVariant} className="text-center max-w-3xl mx-auto mb-20">
            <h2 className="text-4xl md:text-5xl font-black text-[#0B1120] mb-6 tracking-tight">{pricing.sectionTitle}</h2>
            <p className="text-lg text-slate-500">{pricing.sectionSubtitle}</p>
          </motion.div>

          <div className="grid md:grid-cols-2 gap-8 items-center">
            {/* Free Tier */}
            <motion.div variants={fadeUpVariant} className="bg-[#F8FAFC] border border-slate-100 rounded-[2.5rem] p-10 flex flex-col hover:shadow-xl transition-shadow">
              <h3 className="text-2xl font-bold text-[#0B1120] mb-2">{pricing.freeTier.title}</h3>
              <div className="text-5xl font-black text-[#0B1120] mb-6 tracking-tight">{pricing.freeTier.price}</div>
              <p className="text-slate-500 mb-10 flex-1 leading-relaxed">{pricing.freeTier.description}</p>
              <ul className="space-y-5 mb-10">
                {pricing.freeTier.features.map((feature, i) => (
                  <li key={i} className="flex items-center gap-4 text-slate-700 font-medium">
                    <CheckCircle2 className="text-blue-500 w-5 h-5 flex-shrink-0" /> 
                    {feature}
                  </li>
                ))}
              </ul>
              <button 
                onClick={openEnquiry}
                className="w-full py-4 rounded-2xl font-bold bg-white text-[#0B1120] border-2 border-slate-200 hover:border-slate-300 hover:bg-slate-50 transition-all"
              >
                {pricing.freeTier.buttonText}
              </button>
            </motion.div>

            {/* Premium Tier */}
            <motion.div variants={fadeUpVariant} className="bg-[#0B1120] border border-white/10 rounded-[2.5rem] p-10 flex flex-col relative shadow-2xl transform md:-translate-y-8">
              <div className="absolute inset-0 bg-gradient-to-b from-blue-500/10 to-transparent rounded-[2.5rem] pointer-events-none"></div>
              {pricing.premiumTier.badge && (
                <div className="absolute -top-4 right-8 bg-gradient-to-r from-blue-500 to-indigo-500 text-white px-4 py-1.5 rounded-full text-xs font-black tracking-widest uppercase shadow-lg shadow-blue-500/30">
                  {pricing.premiumTier.badge}
                </div>
              )}
              <h3 className="text-2xl font-bold text-white mb-2 relative z-10">{pricing.premiumTier.title}</h3>
              <div className="text-5xl font-black text-white mb-3 tracking-tight relative z-10">
                {pricing.premiumTier.currency}{pricing.premiumTier.price}
                <span className="text-xl text-slate-400 font-medium">{pricing.premiumTier.priceSuffix}</span>
              </div>
              {pricing.premiumTier.subtitle && (
                <p className="text-sm text-blue-400 font-bold mb-8 relative z-10">{pricing.premiumTier.subtitle}</p>
              )}
              <p className="text-slate-300 mb-10 flex-1 leading-relaxed relative z-10">{pricing.premiumTier.description}</p>
              <ul className="space-y-5 mb-10 relative z-10">
                {pricing.premiumTier.features.map((feature, i) => (
                  <li key={i} className="flex items-center gap-4 text-slate-200 font-medium">
                    <CheckCircle2 className="text-blue-400 w-5 h-5 flex-shrink-0" /> 
                    {feature}
                  </li>
                ))}
              </ul>
              <button 
                onClick={openEnquiry}
                className="w-full py-4 rounded-2xl font-bold bg-blue-600 text-white hover:bg-blue-500 hover:shadow-[0_0_30px_rgba(37,99,235,0.3)] transition-all relative z-10"
              >
                {pricing.premiumTier.buttonText}
              </button>
            </motion.div>
          </div>
        </motion.div>
      </section>
    </div>
  );
}
