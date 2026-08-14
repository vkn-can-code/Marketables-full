import React, { useEffect, useState } from 'react';
import { Save, Plus, Trash2, Eye, IndianRupee, Tag, Sparkles, Gift } from 'lucide-react';
import { adminApi } from '../../services/api';
import { Toast } from '../../utils/alert';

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
    features: ['Access to Free Modules', 'Community Support', 'Basic Quizzes'],
    buttonText: 'Sign Up for Free',
    buttonLink: '/register',
  },
  premiumTier: {
    title: 'Program Access',
    price: 49,
    currency: '₹',
    priceSuffix: '/program',
    badge: 'Monthly Program',
    subtitle: 'Includes 90-Days Access',
    description: "Purchase access to a specific month's learning program. Complete it within 90 days to earn your certificate.",
    features: ['Full access to all Program Modules', 'Exclusive video content', 'Advanced quizzes & assignments', 'Earn a Professional Certificate'],
    buttonText: 'Get Started',
    buttonLink: '/register',
  },
  sectionTitle: 'Invest in your career with Marketable',
  sectionSubtitle: 'Get 90 days of access to our intensive monthly learning programs.',
};

export default function PriceManagement() {
  const [pricing, setPricing] = useState<PricingConfig>(defaultPricing);
  const [isSaving, setIsSaving] = useState(false);
  const [isLoading, setIsLoading] = useState(true);
  const [newFreeFeature, setNewFreeFeature] = useState('');
  const [newPremiumFeature, setNewPremiumFeature] = useState('');

  useEffect(() => {
    adminApi.getPricing()
      .then(data => {
        setPricing({ ...defaultPricing, ...data });
        setIsLoading(false);
      })
      .catch(() => {
        setIsLoading(false);
      });
  }, []);

  const handleSave = async () => {
    setIsSaving(true);
    try {
      await adminApi.updatePricing(pricing);
      Toast.fire({ icon: 'success', title: 'Pricing updated successfully!' });
    } catch (e) {
      Toast.fire({ icon: 'error', title: 'Failed to save pricing' });
    } finally {
      setIsSaving(false);
    }
  };

  const addFeature = (tier: 'freeTier' | 'premiumTier', feature: string) => {
    if (!feature.trim()) return;
    setPricing(prev => ({
      ...prev,
      [tier]: {
        ...prev[tier],
        features: [...prev[tier].features, feature.trim()],
      },
    }));
    if (tier === 'freeTier') setNewFreeFeature('');
    else setNewPremiumFeature('');
  };

  const removeFeature = (tier: 'freeTier' | 'premiumTier', index: number) => {
    setPricing(prev => ({
      ...prev,
      [tier]: {
        ...prev[tier],
        features: prev[tier].features.filter((_, i) => i !== index),
      },
    }));
  };

  if (isLoading) {
    return (
      <div className="max-w-7xl mx-auto flex items-center justify-center py-32">
        <div className="animate-spin w-8 h-8 border-4 border-brand-primary border-t-transparent rounded-full"></div>
      </div>
    );
  }

  return (
    <div className="max-w-7xl mx-auto space-y-8">
      {/* Header */}
      <div className="flex flex-col sm:flex-row justify-between items-start sm:items-end gap-4 mb-2">
        <div>
          <h1 className="text-2xl font-bold text-brand-secondary mb-2">Price Management</h1>
          <p className="text-gray-500">Manage global pricing displayed on the public landing page.</p>
        </div>
        <button
          onClick={handleSave}
          disabled={isSaving}
          className="flex items-center gap-2 px-6 py-3 bg-brand-primary text-white font-bold rounded-xl hover:bg-blue-700 transition-all shadow-md disabled:opacity-50"
        >
          <Save className="w-5 h-5" />
          {isSaving ? 'Saving...' : 'Save Changes'}
        </button>
      </div>

      {/* Section Header Config */}
      <div className="bg-white border border-brand-border rounded-2xl p-6 shadow-sm">
        <h2 className="text-lg font-bold text-brand-secondary mb-4 flex items-center gap-2">
          <Sparkles className="w-5 h-5 text-brand-primary" />
          Pricing Section Header
        </h2>
        <div className="grid md:grid-cols-2 gap-6">
          <div>
            <label className="block text-sm font-medium text-gray-500 mb-2">Section Title</label>
            <input
              type="text"
              value={pricing.sectionTitle}
              onChange={(e) => setPricing(prev => ({ ...prev, sectionTitle: e.target.value }))}
              className="w-full px-4 py-3 bg-gray-50 border border-brand-border rounded-xl text-brand-secondary placeholder-gray-400 focus:outline-none focus:ring-2 focus:ring-brand-primary/30 transition-all"
              placeholder="e.g. Invest in your career"
            />
          </div>
          <div>
            <label className="block text-sm font-medium text-gray-500 mb-2">Section Subtitle</label>
            <input
              type="text"
              value={pricing.sectionSubtitle}
              onChange={(e) => setPricing(prev => ({ ...prev, sectionSubtitle: e.target.value }))}
              className="w-full px-4 py-3 bg-gray-50 border border-brand-border rounded-xl text-brand-secondary placeholder-gray-400 focus:outline-none focus:ring-2 focus:ring-brand-primary/30 transition-all"
              placeholder="e.g. Get 90 days of access..."
            />
          </div>
        </div>
      </div>

      <div className="grid lg:grid-cols-2 gap-8">
        {/* Free Tier Card */}
        <div className="bg-white border border-brand-border rounded-2xl overflow-hidden shadow-sm">
          <div className="bg-gray-50 px-6 py-4 border-b border-brand-border flex items-center gap-3">
            <div className="w-10 h-10 rounded-xl bg-green-100 flex items-center justify-center">
              <Gift className="w-5 h-5 text-green-600" />
            </div>
            <div>
              <h3 className="text-lg font-bold text-brand-secondary">Free Tier</h3>
              <p className="text-xs text-gray-500">For new visitors exploring the platform</p>
            </div>
          </div>

          <div className="p-6 space-y-5">
            <div className="grid grid-cols-2 gap-4">
              <div>
                <label className="block text-sm font-medium text-gray-500 mb-2">Card Title</label>
                <input
                  type="text"
                  value={pricing.freeTier.title}
                  onChange={(e) => setPricing(prev => ({ ...prev, freeTier: { ...prev.freeTier, title: e.target.value } }))}
                  className="w-full px-4 py-3 bg-gray-50 border border-brand-border rounded-xl text-brand-secondary focus:outline-none focus:ring-2 focus:ring-brand-primary/30 transition-all"
                />
              </div>
              <div>
                <label className="block text-sm font-medium text-gray-500 mb-2">Price Label</label>
                <input
                  type="text"
                  value={pricing.freeTier.price}
                  onChange={(e) => setPricing(prev => ({ ...prev, freeTier: { ...prev.freeTier, price: e.target.value } }))}
                  className="w-full px-4 py-3 bg-gray-50 border border-brand-border rounded-xl text-brand-secondary focus:outline-none focus:ring-2 focus:ring-brand-primary/30 transition-all"
                  placeholder="Free"
                />
              </div>
            </div>
            <div>
              <label className="block text-sm font-medium text-gray-500 mb-2">Description</label>
              <textarea
                rows={2}
                value={pricing.freeTier.description}
                onChange={(e) => setPricing(prev => ({ ...prev, freeTier: { ...prev.freeTier, description: e.target.value } }))}
                className="w-full px-4 py-3 bg-gray-50 border border-brand-border rounded-xl text-brand-secondary focus:outline-none focus:ring-2 focus:ring-brand-primary/30 transition-all resize-none"
              />
            </div>
            <div className="grid grid-cols-2 gap-4">
              <div>
                <label className="block text-sm font-medium text-gray-500 mb-2">Button Text</label>
                <input
                  type="text"
                  value={pricing.freeTier.buttonText}
                  onChange={(e) => setPricing(prev => ({ ...prev, freeTier: { ...prev.freeTier, buttonText: e.target.value } }))}
                  className="w-full px-4 py-3 bg-gray-50 border border-brand-border rounded-xl text-brand-secondary focus:outline-none focus:ring-2 focus:ring-brand-primary/30 transition-all"
                />
              </div>
              <div>
                <label className="block text-sm font-medium text-gray-500 mb-2">Button Link</label>
                <input
                  type="text"
                  value={pricing.freeTier.buttonLink}
                  onChange={(e) => setPricing(prev => ({ ...prev, freeTier: { ...prev.freeTier, buttonLink: e.target.value } }))}
                  className="w-full px-4 py-3 bg-gray-50 border border-brand-border rounded-xl text-brand-secondary focus:outline-none focus:ring-2 focus:ring-brand-primary/30 transition-all"
                />
              </div>
            </div>

            {/* Features List */}
            <div>
              <label className="block text-sm font-medium text-gray-500 mb-3">Features</label>
              <div className="space-y-2">
                {pricing.freeTier.features.map((feature, index) => (
                  <div key={index} className="flex items-center gap-3 bg-gray-50 px-4 py-2.5 rounded-xl border border-brand-border group">
                    <span className="text-green-500 font-bold text-sm">✓</span>
                    <span className="flex-1 text-sm text-brand-secondary">{feature}</span>
                    <button
                      onClick={() => removeFeature('freeTier', index)}
                      className="opacity-0 group-hover:opacity-100 p-1 text-red-400 hover:text-red-600 hover:bg-red-50 rounded-lg transition-all"
                    >
                      <Trash2 className="w-4 h-4" />
                    </button>
                  </div>
                ))}
              </div>
              <div className="flex gap-2 mt-3">
                <input
                  type="text"
                  value={newFreeFeature}
                  onChange={(e) => setNewFreeFeature(e.target.value)}
                  onKeyDown={(e) => e.key === 'Enter' && addFeature('freeTier', newFreeFeature)}
                  className="flex-1 px-4 py-2.5 bg-gray-50 border border-brand-border rounded-xl text-brand-secondary text-sm focus:outline-none focus:ring-2 focus:ring-brand-primary/30 transition-all"
                  placeholder="Add a feature..."
                />
                <button
                  onClick={() => addFeature('freeTier', newFreeFeature)}
                  className="px-4 py-2.5 bg-brand-primary/10 text-brand-primary rounded-xl hover:bg-brand-primary/20 transition-all"
                >
                  <Plus className="w-4 h-4" />
                </button>
              </div>
            </div>
          </div>
        </div>

        {/* Premium Tier Card */}
        <div className="bg-white border-2 border-brand-primary rounded-2xl overflow-hidden shadow-lg relative">
          <div className="absolute top-4 right-4 bg-brand-primary text-white px-3 py-1 rounded-full text-xs font-bold tracking-wider uppercase">
            Premium
          </div>
          <div className="bg-brand-blue-light px-6 py-4 border-b border-brand-primary/20 flex items-center gap-3">
            <div className="w-10 h-10 rounded-xl bg-brand-primary/10 flex items-center justify-center">
              <IndianRupee className="w-5 h-5 text-brand-primary" />
            </div>
            <div>
              <h3 className="text-lg font-bold text-brand-secondary">Premium Tier</h3>
              <p className="text-xs text-gray-500">Paid program access card</p>
            </div>
          </div>

          <div className="p-6 space-y-5">
            <div className="grid grid-cols-2 gap-4">
              <div>
                <label className="block text-sm font-medium text-gray-500 mb-2">Card Title</label>
                <input
                  type="text"
                  value={pricing.premiumTier.title}
                  onChange={(e) => setPricing(prev => ({ ...prev, premiumTier: { ...prev.premiumTier, title: e.target.value } }))}
                  className="w-full px-4 py-3 bg-gray-50 border border-brand-border rounded-xl text-brand-secondary focus:outline-none focus:ring-2 focus:ring-brand-primary/30 transition-all"
                />
              </div>
              <div>
                <label className="block text-sm font-medium text-gray-500 mb-2">Badge Text</label>
                <input
                  type="text"
                  value={pricing.premiumTier.badge || ''}
                  onChange={(e) => setPricing(prev => ({ ...prev, premiumTier: { ...prev.premiumTier, badge: e.target.value } }))}
                  className="w-full px-4 py-3 bg-gray-50 border border-brand-border rounded-xl text-brand-secondary focus:outline-none focus:ring-2 focus:ring-brand-primary/30 transition-all"
                  placeholder="e.g. Most Popular"
                />
              </div>
            </div>

            <div className="grid grid-cols-3 gap-4">
              <div>
                <label className="block text-sm font-medium text-gray-500 mb-2">Price</label>
                <input
                  type="number"
                  value={pricing.premiumTier.price}
                  onChange={(e) => setPricing(prev => ({ ...prev, premiumTier: { ...prev.premiumTier, price: parseFloat(e.target.value) || 0 } }))}
                  className="w-full px-4 py-3 bg-gray-50 border border-brand-border rounded-xl text-brand-secondary focus:outline-none focus:ring-2 focus:ring-brand-primary/30 transition-all"
                />
              </div>
              <div>
                <label className="block text-sm font-medium text-gray-500 mb-2">Currency</label>
                <input
                  type="text"
                  value={pricing.premiumTier.currency || '₹'}
                  onChange={(e) => setPricing(prev => ({ ...prev, premiumTier: { ...prev.premiumTier, currency: e.target.value } }))}
                  className="w-full px-4 py-3 bg-gray-50 border border-brand-border rounded-xl text-brand-secondary focus:outline-none focus:ring-2 focus:ring-brand-primary/30 transition-all"
                />
              </div>
              <div>
                <label className="block text-sm font-medium text-gray-500 mb-2">Suffix</label>
                <input
                  type="text"
                  value={pricing.premiumTier.priceSuffix || ''}
                  onChange={(e) => setPricing(prev => ({ ...prev, premiumTier: { ...prev.premiumTier, priceSuffix: e.target.value } }))}
                  className="w-full px-4 py-3 bg-gray-50 border border-brand-border rounded-xl text-brand-secondary focus:outline-none focus:ring-2 focus:ring-brand-primary/30 transition-all"
                  placeholder="/program"
                />
              </div>
            </div>

            <div>
              <label className="block text-sm font-medium text-gray-500 mb-2">Subtitle</label>
              <input
                type="text"
                value={pricing.premiumTier.subtitle}
                onChange={(e) => setPricing(prev => ({ ...prev, premiumTier: { ...prev.premiumTier, subtitle: e.target.value } }))}
                className="w-full px-4 py-3 bg-gray-50 border border-brand-border rounded-xl text-brand-secondary focus:outline-none focus:ring-2 focus:ring-brand-primary/30 transition-all"
                placeholder="e.g. Includes 90-Days Access"
              />
            </div>

            <div>
              <label className="block text-sm font-medium text-gray-500 mb-2">Description</label>
              <textarea
                rows={2}
                value={pricing.premiumTier.description}
                onChange={(e) => setPricing(prev => ({ ...prev, premiumTier: { ...prev.premiumTier, description: e.target.value } }))}
                className="w-full px-4 py-3 bg-gray-50 border border-brand-border rounded-xl text-brand-secondary focus:outline-none focus:ring-2 focus:ring-brand-primary/30 transition-all resize-none"
              />
            </div>

            <div className="grid grid-cols-2 gap-4">
              <div>
                <label className="block text-sm font-medium text-gray-500 mb-2">Button Text</label>
                <input
                  type="text"
                  value={pricing.premiumTier.buttonText}
                  onChange={(e) => setPricing(prev => ({ ...prev, premiumTier: { ...prev.premiumTier, buttonText: e.target.value } }))}
                  className="w-full px-4 py-3 bg-gray-50 border border-brand-border rounded-xl text-brand-secondary focus:outline-none focus:ring-2 focus:ring-brand-primary/30 transition-all"
                />
              </div>
              <div>
                <label className="block text-sm font-medium text-gray-500 mb-2">Button Link</label>
                <input
                  type="text"
                  value={pricing.premiumTier.buttonLink}
                  onChange={(e) => setPricing(prev => ({ ...prev, premiumTier: { ...prev.premiumTier, buttonLink: e.target.value } }))}
                  className="w-full px-4 py-3 bg-gray-50 border border-brand-border rounded-xl text-brand-secondary focus:outline-none focus:ring-2 focus:ring-brand-primary/30 transition-all"
                />
              </div>
            </div>

            {/* Premium Features List */}
            <div>
              <label className="block text-sm font-medium text-gray-500 mb-3">Features</label>
              <div className="space-y-2">
                {pricing.premiumTier.features.map((feature, index) => (
                  <div key={index} className="flex items-center gap-3 bg-brand-blue-light/50 px-4 py-2.5 rounded-xl border border-brand-primary/10 group">
                    <span className="text-brand-primary font-bold text-sm">✓</span>
                    <span className="flex-1 text-sm text-brand-secondary">{feature}</span>
                    <button
                      onClick={() => removeFeature('premiumTier', index)}
                      className="opacity-0 group-hover:opacity-100 p-1 text-red-400 hover:text-red-600 hover:bg-red-50 rounded-lg transition-all"
                    >
                      <Trash2 className="w-4 h-4" />
                    </button>
                  </div>
                ))}
              </div>
              <div className="flex gap-2 mt-3">
                <input
                  type="text"
                  value={newPremiumFeature}
                  onChange={(e) => setNewPremiumFeature(e.target.value)}
                  onKeyDown={(e) => e.key === 'Enter' && addFeature('premiumTier', newPremiumFeature)}
                  className="flex-1 px-4 py-2.5 bg-gray-50 border border-brand-border rounded-xl text-brand-secondary text-sm focus:outline-none focus:ring-2 focus:ring-brand-primary/30 transition-all"
                  placeholder="Add a feature..."
                />
                <button
                  onClick={() => addFeature('premiumTier', newPremiumFeature)}
                  className="px-4 py-2.5 bg-brand-primary/10 text-brand-primary rounded-xl hover:bg-brand-primary/20 transition-all"
                >
                  <Plus className="w-4 h-4" />
                </button>
              </div>
            </div>
          </div>
        </div>
      </div>

      {/* Live Preview */}
      <div className="bg-white border border-brand-border rounded-2xl p-6 shadow-sm">
        <h2 className="text-lg font-bold text-brand-secondary mb-6 flex items-center gap-2">
          <Eye className="w-5 h-5 text-brand-primary" />
          Live Preview
        </h2>
        <div className="bg-gray-50 border border-brand-border rounded-2xl p-8">
          <div className="text-center max-w-3xl mx-auto mb-10">
            <h3 className="text-3xl font-bold text-brand-secondary mb-3">{pricing.sectionTitle}</h3>
            <p className="text-base text-gray-600">{pricing.sectionSubtitle}</p>
          </div>

          <div className="grid md:grid-cols-2 gap-6 max-w-3xl mx-auto">
            {/* Free Preview */}
            <div className="bg-white border border-brand-border rounded-2xl p-6 flex flex-col shadow-sm">
              <h4 className="text-xl font-bold text-brand-secondary mb-1">{pricing.freeTier.title}</h4>
              <div className="text-3xl font-black text-brand-secondary mb-4">{pricing.freeTier.price}</div>
              <p className="text-gray-600 text-sm mb-6 flex-1">{pricing.freeTier.description}</p>
              <ul className="space-y-3 mb-6">
                {pricing.freeTier.features.map((f, i) => (
                  <li key={i} className="flex items-center text-gray-700 text-sm">
                    <span className="text-brand-primary mr-2 font-bold">✓</span>{f}
                  </li>
                ))}
              </ul>
              <button className="w-full py-3 rounded-lg font-bold border-2 border-brand-primary text-brand-primary text-sm">
                {pricing.freeTier.buttonText}
              </button>
            </div>

            {/* Premium Preview */}
            <div className="bg-white border-2 border-brand-primary rounded-2xl p-6 flex flex-col relative shadow-lg">
              {pricing.premiumTier.badge && (
                <div className="absolute top-0 right-6 transform -translate-y-1/2 bg-brand-primary text-white px-3 py-1 rounded-full text-xs font-black uppercase tracking-wider">
                  {pricing.premiumTier.badge}
                </div>
              )}
              <h4 className="text-xl font-bold text-brand-secondary mb-1">{pricing.premiumTier.title}</h4>
              <div className="text-3xl font-black text-brand-secondary mb-1">
                {pricing.premiumTier.currency}{pricing.premiumTier.price}
                <span className="text-sm text-gray-500 font-medium">{pricing.premiumTier.priceSuffix}</span>
              </div>
              {pricing.premiumTier.subtitle && (
                <p className="text-xs text-brand-primary font-bold mb-4">{pricing.premiumTier.subtitle}</p>
              )}
              <p className="text-gray-600 text-sm mb-6 flex-1">{pricing.premiumTier.description}</p>
              <ul className="space-y-3 mb-6">
                {pricing.premiumTier.features.map((f, i) => (
                  <li key={i} className="flex items-center text-gray-700 text-sm">
                    <span className="text-brand-primary mr-2 font-bold">✓</span>{f}
                  </li>
                ))}
              </ul>
              <button className="w-full py-3 rounded-lg font-bold bg-brand-primary text-white text-sm">
                {pricing.premiumTier.buttonText}
              </button>
            </div>
          </div>
        </div>
      </div>
    </div>
  );
}
