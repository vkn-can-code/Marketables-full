import React, { useEffect, useState } from 'react';
import { Users, Crown, IndianRupee, CreditCard } from 'lucide-react';
import { adminApi } from '../../services/api';

export default function Overview() {
  const [statsData, setStatsData] = useState({
    totalUsers: 0,
    premiumMembers: 0,
    revenueINR: 0,
    activeSubscriptions: 0
  });

  useEffect(() => {
    adminApi.getOverview()
      .then(data => setStatsData(data))
      .catch(err => console.error('Failed to load overview', err));
  }, []);

  const stats = [
    { label: 'Total Users', value: statsData.totalUsers.toLocaleString(), icon: Users, color: 'text-blue-400' },
    { label: 'Premium Members', value: statsData.premiumMembers.toLocaleString(), icon: Crown, color: 'text-[#E2F835]' },
    { label: 'Revenue (INR)', value: `₹${statsData.revenueINR.toLocaleString()}`, icon: IndianRupee, color: 'text-green-400' },
    { label: 'Active Subscriptions', value: statsData.activeSubscriptions.toLocaleString(), icon: CreditCard, color: 'text-purple-400' },
  ];

  return (
    <div className="max-w-7xl mx-auto space-y-8">
      <div>
        <h1 className="text-2xl font-bold text-white mb-2">Overview</h1>
        <p className="text-gray-400">Monitor your platform's performance and revenue.</p>
      </div>

      <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-6">
        {stats.map((stat, i) => (
          <div key={i} className="bg-[#161616] border border-white/5 rounded-2xl p-6 relative overflow-hidden group">
            {/* Subtle hover gradient */}
            <div className="absolute inset-0 bg-gradient-to-br from-white/5 to-transparent opacity-0 group-hover:opacity-100 transition-opacity"></div>
            
            <div className="flex justify-between items-start mb-4">
              <stat.icon className={`w-6 h-6 ${stat.color}`} />
            </div>
            
            <p className="text-gray-400 text-sm font-medium mb-1">{stat.label}</p>
            <h3 className="text-3xl font-bold text-white tracking-tight">{stat.value}</h3>
          </div>
        ))}
      </div>

      {/* Placeholder for future charts */}
      <div className="grid grid-cols-1 lg:grid-cols-3 gap-6 mt-8">
        <div className="col-span-2 bg-[#161616] border border-white/5 rounded-2xl p-6 h-96 flex items-center justify-center">
          <p className="text-gray-500">Revenue Chart Placeholder</p>
        </div>
        <div className="col-span-1 bg-[#161616] border border-white/5 rounded-2xl p-6 h-96 flex items-center justify-center">
          <p className="text-gray-500">Recent Upgrades Placeholder</p>
        </div>
      </div>
    </div>
  );
}
