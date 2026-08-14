import React, { useEffect, useState } from 'react';
import { Users, Crown, IndianRupee, CreditCard, ArrowUpRight, TrendingUp, Activity } from 'lucide-react';
import { adminApi } from '../../services/api';

export default function Overview() {
  const [statsData, setStatsData] = useState<{
    totalUsers: number;
    premiumMembers: number;
    revenueINR: number;
    activeSubscriptions: number;
    revenueData: { amount: number, percentage: number }[];
    recentUpgrades: { email: string, plan: string, time: string }[];
  }>({
    totalUsers: 0,
    premiumMembers: 0,
    revenueINR: 0,
    activeSubscriptions: 0,
    revenueData: [],
    recentUpgrades: []
  });

  const timeAgo = (dateStr: string) => {
    const diff = Date.now() - new Date(dateStr).getTime();
    const mins = Math.floor(diff / 60000);
    if (mins < 60) return `${Math.max(1, mins)}m ago`;
    const hrs = Math.floor(mins / 60);
    if (hrs < 24) return `${hrs}h ago`;
    return `${Math.floor(hrs / 24)}d ago`;
  };

  useEffect(() => {
    adminApi.getOverview()
      .then(data => setStatsData(prev => ({ ...prev, ...data })))
      .catch(err => console.error('Failed to load overview', err));
  }, []);

  const stats = [
    { label: 'Total Users', value: statsData.totalUsers.toLocaleString(), icon: Users, color: 'from-blue-500 to-blue-600', iconBg: 'bg-blue-500/10', iconColor: 'text-blue-500', change: '+12%' },
    { label: 'Premium Members', value: statsData.premiumMembers.toLocaleString(), icon: Crown, color: 'from-amber-500 to-orange-500', iconBg: 'bg-amber-500/10', iconColor: 'text-amber-500', change: '+8%' },
    { label: 'Revenue (INR)', value: `₹${statsData.revenueINR.toLocaleString()}`, icon: IndianRupee, color: 'from-emerald-500 to-green-600', iconBg: 'bg-emerald-500/10', iconColor: 'text-emerald-500', change: '+23%' },
    { label: 'Active Subscriptions', value: statsData.activeSubscriptions.toLocaleString(), icon: CreditCard, color: 'from-violet-500 to-purple-600', iconBg: 'bg-violet-500/10', iconColor: 'text-violet-500', change: '+5%' },
  ];

  const [activeCarouselIndex, setActiveCarouselIndex] = useState(0);
  const carouselRef = React.useRef<HTMLDivElement>(null);

  useEffect(() => {
    const interval = setInterval(() => {
      if (carouselRef.current) {
        const isMobile = window.innerWidth < 768;
        if (!isMobile) return;
        const maxScroll = carouselRef.current.scrollWidth - carouselRef.current.clientWidth;
        let nextScroll = carouselRef.current.scrollLeft + carouselRef.current.clientWidth;
        if (nextScroll >= maxScroll + 10) nextScroll = 0;
        carouselRef.current.scrollTo({ left: nextScroll, behavior: 'smooth' });
      }
    }, 4000);
    return () => clearInterval(interval);
  }, []);

  return (
    <div className="max-w-7xl mx-auto space-y-6 md:space-y-8 pb-10 animate-fade-in-up">
      {/* ===== MOBILE GREETING ===== */}
      <div className="md:hidden relative overflow-hidden">
        <div className="bg-gradient-to-br from-[#0B1628] via-[#0F1D35] to-[#162447] rounded-3xl p-6 relative overflow-hidden">
          <div className="absolute top-0 right-0 w-32 h-32 bg-brand-primary/20 rounded-full blur-[60px] pointer-events-none animate-float"></div>
          <div className="absolute bottom-0 left-0 w-24 h-24 bg-blue-400/10 rounded-full blur-[40px] pointer-events-none"></div>
          <div className="relative z-10 flex items-center justify-between">
            <div>
              <p className="text-[11px] font-bold text-blue-300/60 tracking-widest uppercase mb-1">Command Center</p>
              <h1 className="text-2xl font-black text-white">Welcome, Admin</h1>
              <p className="text-xs text-blue-200/40 mt-1">Monitor your platform's performance</p>
            </div>
            <div className="w-12 h-12 rounded-2xl bg-white/5 border border-white/10 flex items-center justify-center">
              <Activity className="w-6 h-6 text-brand-primary" />
            </div>
          </div>
        </div>
      </div>

      {/* ===== DESKTOP HEADING ===== */}
      <div className="hidden md:flex items-end justify-between">
        <div>
          <h1 className="text-2xl font-bold text-brand-secondary mb-1">Overview</h1>
          <p className="text-gray-400 text-sm">Monitor your platform's performance and revenue.</p>
        </div>
        <div className="flex items-center gap-2 text-xs text-gray-400 bg-white border border-brand-border rounded-xl px-4 py-2.5 shadow-sm">
          <div className="w-2 h-2 bg-emerald-400 rounded-full animate-pulse"></div>
          Live Data
        </div>
      </div>

      {/* ===== DESKTOP STAT CARDS ===== */}
      <div className="hidden md:grid grid-cols-2 lg:grid-cols-4 gap-5 animate-stagger">
        {stats.map((stat, i) => (
          <div key={i} className="bg-white border border-gray-100 rounded-2xl p-6 relative overflow-hidden group card-hover">
            {/* Gradient accent line */}
            <div className={`absolute top-0 left-0 right-0 h-[3px] bg-gradient-to-r ${stat.color} opacity-0 group-hover:opacity-100 transition-opacity duration-500`}></div>
            
            <div className="flex justify-between items-start mb-4">
              <div className={`w-11 h-11 rounded-xl ${stat.iconBg} flex items-center justify-center transition-transform group-hover:scale-110 duration-300`}>
                <stat.icon className={`w-5 h-5 ${stat.iconColor}`} />
              </div>
              <span className="inline-flex items-center gap-1 text-xs font-semibold text-emerald-600 bg-emerald-50 px-2 py-1 rounded-lg">
                <ArrowUpRight className="w-3 h-3" /> {stat.change}
              </span>
            </div>
            
            <p className="text-gray-400 text-xs font-medium mb-1 uppercase tracking-wider">{stat.label}</p>
            <h3 className="text-2xl lg:text-3xl font-bold text-brand-secondary tracking-tight">{stat.value}</h3>
          </div>
        ))}
      </div>

      {/* ===== MOBILE STAT CAROUSEL ===== */}
      <div className="md:hidden">
        <div className="flex justify-between items-end mb-3 px-1">
          <h2 className="text-base font-bold text-brand-secondary">Live Metrics</h2>
          <div className="flex gap-1.5 items-center">
            {stats.map((_, i) => (
              <div 
                key={i} 
                className={`h-1.5 rounded-full transition-all duration-300 ${
                  activeCarouselIndex === i 
                    ? 'w-5 bg-brand-primary' 
                    : 'w-1.5 bg-gray-300'
                }`} 
              />
            ))}
          </div>
        </div>
        
        <div 
          ref={carouselRef}
          className="flex overflow-x-auto gap-3 pb-3 snap-x snap-mandatory hide-scrollbar -mx-4 px-4"
          onScroll={(e) => {
            const target = e.target as HTMLDivElement;
            const scrollPosition = target.scrollLeft;
            const itemWidth = target.clientWidth;
            const newIndex = Math.round(scrollPosition / itemWidth);
            if (newIndex !== activeCarouselIndex) setActiveCarouselIndex(newIndex);
          }}
        >
          {stats.map((stat, i) => (
            <div key={i} className="min-w-[80%] sm:min-w-[280px] snap-center bg-white border border-gray-100 rounded-2xl p-5 relative overflow-hidden shadow-sm">
              <div className={`absolute top-0 left-0 right-0 h-[3px] bg-gradient-to-r ${stat.color}`}></div>
              <div className="flex justify-between items-center mb-4">
                <div className={`w-10 h-10 rounded-xl ${stat.iconBg} flex items-center justify-center`}>
                  <stat.icon className={`w-5 h-5 ${stat.iconColor}`} />
                </div>
                <span className="inline-flex items-center gap-1 text-xs font-semibold text-emerald-600 bg-emerald-50 px-2 py-1 rounded-lg">
                  <ArrowUpRight className="w-3 h-3" /> {stat.change}
                </span>
              </div>
              <p className="text-gray-400 text-xs font-medium mb-1 uppercase tracking-wider">{stat.label}</p>
              <h3 className="text-2xl font-bold text-brand-secondary tracking-tight">{stat.value}</h3>
            </div>
          ))}
        </div>
      </div>

      {/* ===== CHARTS & LISTS ===== */}
      <div className="grid grid-cols-1 lg:grid-cols-3 gap-5">
        {/* Revenue Bar Chart */}
        <div className="col-span-1 lg:col-span-2 bg-white border border-gray-100 rounded-2xl p-5 md:p-6 h-64 md:h-96 flex flex-col relative overflow-hidden card-hover">
          <div className="absolute top-0 right-0 w-48 h-48 bg-brand-primary/5 rounded-full blur-[80px] pointer-events-none"></div>
          <div className="flex flex-col sm:flex-row justify-between sm:items-center mb-6 gap-2 relative z-10">
            <div className="flex items-center gap-3">
              <div className="w-9 h-9 rounded-lg bg-brand-primary/10 flex items-center justify-center">
                <TrendingUp className="w-4 h-4 text-brand-primary" />
              </div>
              <h3 className="text-base font-bold text-brand-secondary">Monthly Revenue</h3>
            </div>
            <span className="text-xs font-semibold text-emerald-600 bg-emerald-50 px-3 py-1.5 rounded-lg inline-flex items-center gap-1 self-start sm:self-auto">
              <ArrowUpRight className="w-3 h-3" /> +12% vs last month
            </span>
          </div>
          <div className="flex-1 flex items-end gap-1.5 md:gap-3 relative z-10">
            {statsData.revenueData.length === 0 && (
              <div className="w-full text-center text-gray-400 text-sm font-medium pb-10">No revenue data for this year yet.</div>
            )}
            {statsData.revenueData.map((data, i) => (
              <div key={i} className="flex-1 flex flex-col items-center gap-1.5 group/bar cursor-pointer">
                <div className="w-full relative flex justify-center">
                  <div className="absolute -top-9 opacity-0 group-hover/bar:opacity-100 bg-brand-secondary text-white text-[10px] font-bold py-1 px-2 rounded-lg transition-all duration-200 whitespace-nowrap shadow-lg">
                    ₹{data.amount.toLocaleString()}
                  </div>
                  <div 
                    className="w-full bg-gradient-to-t from-brand-primary to-blue-400 rounded-t-lg opacity-70 group-hover/bar:opacity-100 transition-all duration-500 shadow-sm" 
                    style={{ height: `${Math.max(4, data.percentage)}%`, transition: 'height 0.8s cubic-bezier(0.4, 0, 0.2, 1)' }}
                  />
                </div>
                <span className="text-[10px] md:text-xs text-gray-400 font-medium">
                  {['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'][i]}
                </span>
              </div>
            ))}
          </div>
        </div>

        {/* Recent Upgrades List */}
        <div className="col-span-1 bg-white border border-gray-100 rounded-2xl p-5 md:p-6 h-64 md:h-96 flex flex-col overflow-hidden relative card-hover">
          <div className="flex justify-between items-center mb-5 relative z-10">
            <div className="flex items-center gap-3">
              <div className="w-9 h-9 rounded-lg bg-amber-500/10 flex items-center justify-center">
                <Crown className="w-4 h-4 text-amber-500" />
              </div>
              <h3 className="text-base font-bold text-brand-secondary">Recent Upgrades</h3>
            </div>
          </div>
          <div className="flex-1 overflow-y-auto hide-scrollbar space-y-2.5 relative z-10">
            {statsData.recentUpgrades.length === 0 && (
              <div className="flex flex-col items-center justify-center text-center py-10 gap-3">
                <div className="w-14 h-14 rounded-2xl bg-gray-100 flex items-center justify-center">
                  <Crown className="w-6 h-6 text-gray-300" />
                </div>
                <p className="text-gray-400 text-sm">No recent upgrades found.</p>
              </div>
            )}
            {statsData.recentUpgrades.map((upgrade, i) => (
              <div key={i} className="flex items-center justify-between p-3 bg-gray-50 hover:bg-brand-blue-light/50 rounded-xl transition-all duration-200 cursor-pointer group" style={{animationDelay: `${i * 0.05}s`}}>
                <div className="flex items-center gap-3 overflow-hidden">
                  <div className="w-9 h-9 rounded-full bg-gradient-to-br from-brand-primary to-blue-400 flex items-center justify-center flex-shrink-0 shadow-sm">
                    <span className="font-bold text-white text-xs">{upgrade.email.charAt(0).toUpperCase()}</span>
                  </div>
                  <div className="overflow-hidden">
                    <p className="text-sm font-semibold text-brand-secondary truncate">{upgrade.email}</p>
                    <p className="text-[11px] text-brand-primary font-medium">{upgrade.plan}</p>
                  </div>
                </div>
                <span className="text-[11px] text-gray-400 font-medium whitespace-nowrap ml-2">{timeAgo(upgrade.time)}</span>
              </div>
            ))}
          </div>
        </div>
      </div>
    </div>
  );
}
