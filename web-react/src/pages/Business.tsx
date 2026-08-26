import React from 'react';
import { useNavigate } from 'react-router-dom';
import { Briefcase, BarChart, Users, CheckCircle, TrendingUp } from 'lucide-react';

export default function Business() {
  const navigate = useNavigate();

  return (
    <div className="bg-white min-h-screen font-sans">
      {/* Hero Section */}
      <section className="bg-brand-primary text-white py-20 px-6 lg:px-12">
        <div className="max-w-7xl mx-auto flex flex-col lg:flex-row items-center gap-16">
          <div className="flex-1 max-w-2xl text-center lg:text-left">
            <h1 className="text-5xl md:text-6xl font-extrabold leading-tight mb-6 tracking-tight">
              Transform your talent <br/> with Marketable
            </h1>
            <p className="text-xl opacity-90 mb-10 leading-relaxed">
              Equip your teams with the critical skills they need to drive innovation. We provide world-class training programs customized for enterprise growth.
            </p>
            <div className="flex flex-col sm:flex-row gap-4 justify-center lg:justify-start">
              <button className="bg-white text-brand-primary px-8 py-4 rounded font-bold text-lg hover:bg-gray-100 transition-colors shadow-lg">
                Request a Demo
              </button>
              <button 
                onClick={() => navigate('/browse')}
                className="bg-transparent border border-white text-brand-secondary px-8 py-4 rounded font-bold text-lg hover:bg-gray-200 transition-colors"
              >
                Explore Catalog
              </button>
            </div>
          </div>
          <div className="flex-1 w-full max-w-md bg-white rounded-2xl p-8 shadow-2xl text-gray-900">
            <h3 className="text-2xl font-bold mb-6 text-center">Contact Sales</h3>
            <form className="space-y-4">
              <div className="grid grid-cols-2 gap-4">
                <div>
                  <label className="block text-sm font-semibold text-gray-700 mb-1">First Name</label>
                  <input type="text" className="w-full border border-gray-300 rounded p-3 focus:outline-none focus:border-brand-primary" />
                </div>
                <div>
                  <label className="block text-sm font-semibold text-gray-700 mb-1">Last Name</label>
                  <input type="text" className="w-full border border-gray-300 rounded p-3 focus:outline-none focus:border-brand-primary" />
                </div>
              </div>
              <div>
                <label className="block text-sm font-semibold text-gray-700 mb-1">Work Email</label>
                <input type="email" className="w-full border border-gray-300 rounded p-3 focus:outline-none focus:border-brand-primary" />
              </div>
              <div>
                <label className="block text-sm font-semibold text-gray-700 mb-1">Company Name</label>
                <input type="text" className="w-full border border-gray-300 rounded p-3 focus:outline-none focus:border-brand-primary" />
              </div>
              <div>
                <label className="block text-sm font-semibold text-gray-700 mb-1">Job Title</label>
                <select className="w-full border border-gray-300 rounded p-3 focus:outline-none focus:border-brand-primary bg-white">
                  <option>HR / L&D Professional</option>
                  <option>Executive / C-Level</option>
                  <option>Manager / Director</option>
                  <option>Other</option>
                </select>
              </div>
              <button type="button" className="w-full bg-brand-primary text-white font-bold py-4 rounded hover:bg-blue-700 transition-colors mt-4">
                Submit
              </button>
            </form>
          </div>
        </div>
      </section>

      {/* Social Proof */}
      <section className="py-12 border-b border-gray-200 bg-gray-50">
        <div className="max-w-7xl mx-auto px-6 text-center">
          <p className="text-gray-500 font-bold uppercase tracking-wider text-sm mb-8">Trusted by forward-thinking companies</p>
          <div className="flex flex-wrap justify-center gap-12 text-gray-500">
            <span className="text-2xl font-black">Spotify</span>
            <span className="text-2xl font-black">Stripe</span>
            <span className="text-2xl font-black">Slack</span>
            <span className="text-2xl font-black">Airbnb</span>
          </div>
        </div>
      </section>

      {/* Features */}
      <section className="py-24 px-6 lg:px-12 max-w-7xl mx-auto">
        <div className="text-center mb-16">
          <h2 className="text-4xl font-bold text-gray-900 mb-4">Why choose Marketable for Business?</h2>
          <p className="text-xl text-gray-600 max-w-2xl mx-auto">Build a culture of continuous learning with tools designed for organizational growth.</p>
        </div>
        <div className="grid md:grid-cols-3 gap-12">
          <div className="text-center">
            <div className="w-16 h-16 rounded-full bg-blue-100 flex items-center justify-center mx-auto mb-6">
              <Briefcase className="text-brand-primary" size={32} />
            </div>
            <h3 className="text-xl font-bold text-gray-900 mb-3">Curated Curriculum</h3>
            <p className="text-gray-600">Access thousands of high-quality courses mapped to critical roles and skills in your industry.</p>
          </div>
          <div className="text-center">
            <div className="w-16 h-16 rounded-full bg-blue-100 flex items-center justify-center mx-auto mb-6">
              <BarChart className="text-brand-primary" size={32} />
            </div>
            <h3 className="text-xl font-bold text-gray-900 mb-3">Skill Tracking & Analytics</h3>
            <p className="text-gray-600">Measure ROI and track employee progress with advanced reporting and skill dashboards.</p>
          </div>
          <div className="text-center">
            <div className="w-16 h-16 rounded-full bg-blue-100 flex items-center justify-center mx-auto mb-6">
              <Users className="text-brand-primary" size={32} />
            </div>
            <h3 className="text-xl font-bold text-gray-900 mb-3">Seamless Integration</h3>
            <p className="text-gray-600">Integrate effortlessly with your existing LMS and provide single sign-on (SSO) for your team.</p>
          </div>
        </div>
      </section>
    </div>
  );
}
