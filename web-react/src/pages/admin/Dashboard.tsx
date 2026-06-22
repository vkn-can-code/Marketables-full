import React, { useEffect, useState } from 'react';
import { motion } from 'framer-motion';
import { Users, CreditCard, TrendingUp, Activity } from 'lucide-react';
import { adminApi } from '../../services/api';

const Dashboard = () => {
  const [stats, setStats] = useState({ totalUsers: 0, premiumUsers: 0, estimatedRevenue: 0 });

  useEffect(() => {
    adminApi.getUsers().then((users) => {
      const premiumUsers = users.filter((u: any) => u.isPremium).length;
      setStats({
        totalUsers: users.length,
        premiumUsers: premiumUsers,
        estimatedRevenue: premiumUsers * 4999 // Basic estimation based on standard price
      });
    }).catch(err => console.error("Failed to load users", err));
  }, []);

  const cards = [
    { title: 'Total Users', value: stats.totalUsers.toLocaleString(), icon: Users, color: 'from-brand-lime to-yellow-400' },
    { title: 'Premium Members', value: stats.premiumUsers.toLocaleString(), icon: Activity, color: 'from-brand-lime to-yellow-400' },
    { title: 'Revenue (INR)', value: `₹${(stats.estimatedRevenue).toLocaleString()}`, icon: TrendingUp, color: 'from-brand-lime to-yellow-400' },
    { title: 'Active Subscriptions', value: stats.premiumUsers.toString(), icon: CreditCard, color: 'from-brand-lime to-yellow-400' },
  ];

  return (
    <div className="space-y-8">
      <div>
        <h2 className="text-3xl font-bold tracking-tight text-white">Overview</h2>
        <p className="text-gray-400 mt-1">Monitor your platform's performance and revenue.</p>
      </div>

      <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-6">
        {cards.map((card, i) => (
          <motion.div
            key={card.title}
            initial={{ opacity: 0, y: 20 }}
            animate={{ opacity: 1, y: 0 }}
            transition={{ delay: i * 0.1 }}
            className="bg-[#1a1a1a] border border-white/5 p-6 rounded-2xl relative overflow-hidden group"
          >
            <div className={`absolute inset-0 bg-gradient-to-br ${card.color} opacity-0 group-hover:opacity-10 transition-opacity duration-500`} />
            
            <div className="flex items-center justify-between mb-4">
              <div className={`p-3 rounded-xl bg-gradient-to-br ${card.color} bg-opacity-10 text-brand-navy shadow-lg`}>
                <card.icon size={24} />
              </div>
            </div>
            
            <div>
              <p className="text-gray-400 text-sm font-medium">{card.title}</p>
              <h3 className="text-3xl font-bold text-white mt-1">{card.value}</h3>
            </div>
          </motion.div>
        ))}
      </div>
    </div>
  );
};

export default Dashboard;
