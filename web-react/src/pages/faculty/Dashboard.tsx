import React, { useEffect, useState } from 'react';
import { Users, Video, Clock, TrendingUp, HelpCircle } from 'lucide-react';
import { adminApi } from '../../services/api';

export default function Dashboard() {
  const [statsData, setStatsData] = useState({ enrolled: 0, videos: 0 });
  const [recentVideos, setRecentVideos] = useState<any[]>([]);

  useEffect(() => {
    async function fetchData() {
      try {
        const users = await adminApi.getUsers();
        const courses = await adminApi.getContent();
        
        const students = users.filter((u: any) => u.role === 'STUDENT' || !u.role);
        
        let totalVideos = 0;
        let allVideos: any[] = [];
        courses.forEach((c: any) => {
          c.modules?.forEach((m: any) => {
            totalVideos += m.videos?.length || 0;
            if (m.videos) {
               allVideos = [...allVideos, ...m.videos];
            }
          });
        });
        
        setStatsData({ enrolled: students.length, videos: totalVideos });
        setRecentVideos(allVideos.slice(0, 3)); // show first 3 for now
      } catch (e) {
        console.error(e);
      }
    }
    fetchData();
  }, []);

  const stats = [
    { label: 'Total Enrolled', value: statsData.enrolled.toString(), change: 'Live', icon: Users },
    { label: 'Published Videos', value: statsData.videos.toString(), change: 'Live', icon: Video },
    { label: 'Total Watch Time', value: '-- hrs', change: 'Live', icon: Clock },
    { label: 'Avg. Quiz Score', value: '-- %', change: 'Live', icon: TrendingUp },
  ];

  return (
    <div className="max-w-7xl mx-auto space-y-8">
      <div>
        <h1 className="text-3xl font-bold text-white mb-2">Welcome back, Dr. Smith</h1>
        <p className="text-gray-400">Here's what's happening with your courses today.</p>
      </div>

      {/* Stats Grid */}
      <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-6">
        {stats.map((stat, index) => (
          <div key={index} className="bg-[#161616] border border-white/5 p-6 rounded-2xl relative overflow-hidden group">
            <div className="absolute top-0 right-0 w-32 h-32 bg-[#5eead4] rounded-full blur-[60px] opacity-10 group-hover:opacity-20 transition-opacity"></div>
            
            <div className="relative z-10 flex justify-between items-start mb-4">
              <div className="w-12 h-12 bg-white/5 rounded-xl flex items-center justify-center border border-white/10">
                <stat.icon className="w-6 h-6 text-[#5eead4]" />
              </div>
              <span className="text-green-400 text-sm font-medium bg-green-400/10 px-2 py-1 rounded-lg">
                {stat.change}
              </span>
            </div>
            
            <div className="relative z-10">
              <h3 className="text-gray-400 text-sm font-medium mb-1">{stat.label}</h3>
              <p className="text-3xl font-bold text-white">{stat.value}</p>
            </div>
          </div>
        ))}
      </div>

      {/* Recent Activity / Performance */}
      <div className="grid grid-cols-1 lg:grid-cols-3 gap-6">
        <div className="lg:col-span-2 bg-[#161616] border border-white/5 p-6 rounded-2xl">
          <h2 className="text-lg font-bold text-white mb-6">Recent Video Performance</h2>
          <div className="space-y-4">
            {recentVideos.length === 0 ? (
                <p className="text-gray-500 text-sm">No videos published yet.</p>
            ) : recentVideos.map((video, idx) => (
              <div key={idx} className="flex items-center justify-between p-4 bg-[#111111] rounded-xl border border-white/5">
                <div className="flex items-center gap-4">
                  <div className="w-12 h-12 bg-gray-800 rounded-lg flex items-center justify-center">
                    <Video className="w-6 h-6 text-gray-500" />
                  </div>
                  <div>
                    <h4 className="text-white font-medium">{video.title}</h4>
                    <p className="text-xs text-gray-500">{new Date(video.scheduledDate || video.createdAt).toLocaleDateString()}</p>
                  </div>
                </div>
                <div className="text-right">
                  <p className="text-white font-medium">-- Views</p>
                  <p className="text-xs text-gray-500">-- Likes</p>
                </div>
              </div>
            ))}
          </div>
        </div>

        <div className="bg-[#161616] border border-white/5 p-6 rounded-2xl">
          <h2 className="text-lg font-bold text-white mb-6">Quick Actions</h2>
          <div className="space-y-4">
            <button className="w-full flex items-center gap-3 p-4 bg-[#5eead4]/10 hover:bg-[#5eead4]/20 border border-[#5eead4]/20 rounded-xl transition-colors group">
              <div className="w-10 h-10 bg-[#5eead4]/20 rounded-lg flex items-center justify-center group-hover:scale-110 transition-transform">
                <Video className="w-5 h-5 text-[#5eead4]" />
              </div>
              <div className="text-left">
                <h4 className="text-[#5eead4] font-medium">Upload New Video</h4>
                <p className="text-xs text-[#5eead4]/60">Add content to your modules</p>
              </div>
            </button>
            <button className="w-full flex items-center gap-3 p-4 bg-white/5 hover:bg-white/10 border border-white/10 rounded-xl transition-colors group">
              <div className="w-10 h-10 bg-white/10 rounded-lg flex items-center justify-center group-hover:scale-110 transition-transform">
                <HelpCircle className="w-5 h-5 text-gray-400" />
              </div>
              <div className="text-left">
                <h4 className="text-white font-medium">Create Quiz</h4>
                <p className="text-xs text-gray-500">Test student knowledge</p>
              </div>
            </button>
          </div>
        </div>
      </div>
    </div>
  );
}
