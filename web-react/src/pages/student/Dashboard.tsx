import React, { useEffect, useState } from 'react';
import { studentApi } from '../../services/api';
import { PlayCircle, Play, MoreVertical, Play as PlayIcon, Clock, Flame, Award } from 'lucide-react';
import { useNavigate } from 'react-router-dom';

export default function Dashboard() {
  const [analytics, setAnalytics] = useState<any>(null);
  const [programs, setPrograms] = useState<any[]>([]);
  const [loading, setLoading] = useState(true);
  const navigate = useNavigate();

  const userStr = localStorage.getItem('user');
  const initialUser = userStr ? JSON.parse(userStr) : null;
  const [userFullName, setUserFullName] = useState(initialUser?.fullName || 'Student');

  useEffect(() => {
    studentApi.getProfile()
      .then(profile => {
        setUserFullName(profile.fullName || 'Student');
        if (initialUser) {
          const updatedUser = { ...initialUser, fullName: profile.fullName };
          localStorage.setItem('user', JSON.stringify(updatedUser));
        }
      })
      .catch(err => console.error('Failed to load profile', err));

    Promise.all([
      studentApi.getDashboard(),
      studentApi.getPrograms()
    ]).then(([analyticsData, programsData]) => {
      setAnalytics(analyticsData);
      setPrograms(programsData);
      setLoading(false);
    }).catch(err => {
      console.error('Failed to load dashboard data', err);
      setLoading(false);
    });
  }, []);

  if (loading) {
    return (
      <div className="p-8 flex justify-center items-center h-full">
        <div className="animate-spin rounded-full h-8 w-8 border-b-2 border-blue-600"></div>
      </div>
    );
  }

  const currentProgram = programs.find(p => !p.isLocked) || null;

  // Extract all videos from programs to simulate "Recently Added" and "Continue Watching"
  let allVideos: any[] = [];
  programs.forEach(p => {
    p.modules?.forEach((m: any) => {
      m.videos?.forEach((v: any) => {
        allVideos.push({ ...v, programTitle: p.title, programId: p.id });
      });
      m.children?.forEach((c: any) => {
        c.videos?.forEach((v: any) => {
          allVideos.push({ ...v, programTitle: p.title, programId: p.id });
        });
      });
    });
  });

  const recentlyAdded = programs.slice(0, 3); // Just show top 3 programs as "recently added" courses
  const continueWatching = allVideos.slice(0, 3); // Show top 3 videos

  // Stats
  const hoursLearned = analytics?.totalScreenTimeSec ? (analytics.totalScreenTimeSec / 3600).toFixed(1) : '0';
  const streak = analytics?.videoProgress?.streak || 0;
  const certificates = analytics?.videoProgress?.certificates || 0;

  // Progress Circle calculations
  const percentage = analytics?.videoProgress?.completionPercentage || 0;
  const radius = 36;
  const circumference = 2 * Math.PI * radius;
  const strokeDashoffset = circumference - (percentage / 100) * circumference;

  // Dynamic monthly progress from actual programs
  const monthlyProgress = programs.map(p => ({
    month: p.monthName ? p.monthName.substring(0, 3) : 'Mth',
    videos: p.totalVideos || 0,
    progress: p.progressPercentage || 0,
    active: currentProgram ? p.id === currentProgram.id : false
  }));

  const firstName = userFullName.split(' ')[0];

  return (
    <div className="bg-[#F4F7FA] min-h-screen text-gray-800 font-sans p-6 md:p-8">
      
      {/* Header */}
      <div className="mb-8">
        <h1 className="text-2xl font-extrabold text-gray-900 flex items-center gap-2 mb-1">
          Good Morning, {firstName} <span>👋</span>
        </h1>
        <p className="text-gray-500 text-sm font-medium">Keep learning and achieve your goals!</p>
      </div>

      {/* New Month Release Banner */}
      {(() => {
        const newAvailableProgram = programs.find(p => p.status === 'PUBLISHED' && p.subscriptionStatus === 'NONE');
        if (newAvailableProgram) {
          return (
            <div className="mb-8 bg-gradient-to-r from-brand-primary to-[#d0e52b] rounded-2xl p-6 md:p-8 flex flex-col md:flex-row items-center justify-between gap-6 shadow-[0_10px_40px_rgba(226,248,53,0.3)] border border-brand-primary/50 relative overflow-hidden">
              <div className="absolute -right-10 -top-10 w-40 h-40 bg-white/20 rounded-full blur-2xl"></div>
              <div className="relative z-10 text-center md:text-left">
                <span className="inline-block px-3 py-1 bg-brand-darkest text-brand-primary text-xs font-bold rounded-full mb-3 uppercase tracking-wider">
                  New Learning Program Released
                </span>
                <h2 className="text-2xl md:text-3xl font-black text-brand-darkest mb-2 leading-tight">
                  {newAvailableProgram.monthName} Program Available
                </h2>
                <p className="text-brand-darkest/80 font-medium max-w-md">
                  {newAvailableProgram.description || 'Unlock the newest curriculum to continue your learning journey and get access to exclusive content.'}
                </p>
              </div>
              <div className="relative z-10 flex-shrink-0 w-full md:w-auto">
                <button 
                  onClick={() => navigate(`/checkout/${newAvailableProgram.id}`)}
                  className="w-full md:w-auto bg-brand-darkest text-white px-8 py-4 rounded-xl font-bold hover:bg-black transition-all shadow-lg flex items-center justify-center gap-2"
                >
                  Unlock {newAvailableProgram.monthName} Program
                </button>
              </div>
            </div>
          );
        }
        return null;
      })()}

      {/* Top Row: Current Program & Your Progress */}
      <div className="grid grid-cols-1 lg:grid-cols-3 gap-6 mb-8">
        
        {/* Current Program Card */}
        <div className="lg:col-span-2 bg-gradient-to-r from-[#F4F9FF] to-[#E6F0FF] rounded-3xl p-8 relative overflow-hidden flex flex-col justify-between border border-blue-50">
          <div className="relative z-10 w-full md:w-3/5">
            <span className="text-xs font-bold text-blue-500 uppercase tracking-wider mb-2 block">Current Program</span>
            <h2 className="text-2xl font-black text-gray-900 mb-6">
              {currentProgram ? currentProgram.title : 'August Learning Program'}
            </h2>
            
            <div className="flex items-center gap-6 text-sm font-semibold text-gray-600 mb-6">
              <div className="flex items-center gap-2">
                <PlayCircle className="w-4 h-4" />
                <span>{currentProgram?.totalVideos ?? 0} Videos</span>
              </div>
              <div className="flex items-center gap-2">
                <div className="w-4 h-4 rounded-full border-2 border-gray-600 flex items-center justify-center">
                  <div className="w-1.5 h-1.5 bg-gray-600 rounded-full"></div>
                </div>
                <span>{currentProgram?.completedVideos ?? 0} Completed</span>
              </div>
            </div>

            <div className="flex items-center gap-4 mb-8">
              <div className="flex-1 h-1.5 bg-blue-100 rounded-full overflow-hidden">
                <div 
                  className="h-full bg-blue-600 rounded-full" 
                  style={{ width: `${currentProgram?.progressPercentage ?? 0}%` }}
                ></div>
              </div>
              <span className="text-sm font-bold text-gray-900">{currentProgram?.progressPercentage ?? 0}%</span>
            </div>

            <button 
              onClick={() => currentProgram && navigate(`/student/program/${currentProgram.id}`)}
              className="bg-[#0B2163] hover:bg-[#061545] text-white px-8 py-3 rounded-xl font-semibold text-sm transition-colors flex items-center gap-2 shadow-lg shadow-blue-900/20"
            >
              <Play className="w-4 h-4 fill-current" /> Continue Learning
            </button>
          </div>

          {/* CSS Illustration Area */}
          <div className="hidden md:block absolute right-0 bottom-0 h-full w-2/5 max-w-[300px]">
            {/* Plant */}
            <div className="absolute bottom-6 left-10 flex flex-col items-center">
              <div className="relative w-12 h-16">
                <div className="absolute bottom-0 left-1/2 -translate-x-1/2 w-2 h-10 bg-green-400 rounded-full"></div>
                <div className="absolute bottom-4 left-1/2 -translate-x-full w-8 h-8 bg-green-300 rounded-full origin-bottom-right -rotate-45"></div>
                <div className="absolute bottom-6 left-1/2 w-8 h-8 bg-green-300 rounded-full origin-bottom-left rotate-45"></div>
                <div className="absolute bottom-10 left-1/2 -translate-x-1/2 w-8 h-10 bg-green-400 rounded-full"></div>
              </div>
              <div className="w-10 h-10 bg-blue-500 rounded-b-lg mt-1 relative z-10"></div>
              <div className="w-12 h-2 bg-blue-600 rounded-full -mt-10 relative z-20"></div>
            </div>

            {/* Books & Screen */}
            <div className="absolute bottom-6 right-10 flex items-end">
              <div className="flex flex-col gap-1 mr-2 relative z-10">
                <div className="w-16 h-4 bg-yellow-400 rounded-sm"></div>
                <div className="w-18 h-4 bg-gray-300 rounded-sm"></div>
                <div className="w-16 h-4 bg-blue-400 rounded-sm"></div>
              </div>
              <div className="w-32 h-40 bg-[#0B2163] rounded-t-xl rounded-br-xl relative shadow-2xl flex items-center justify-center -ml-8">
                <div className="absolute top-0 right-4 w-4 h-10 bg-blue-400 opacity-80 rounded-b-sm"></div>
                <Play className="w-12 h-12 text-blue-500/30 fill-current" />
              </div>
            </div>
          </div>
        </div>

        {/* Your Progress Card */}
        <div className="bg-white rounded-3xl p-8 border border-gray-100 shadow-sm flex flex-col">
          <h3 className="font-bold text-gray-900 mb-6">Your Progress</h3>
          <div className="flex-1 flex items-center justify-between">
            {/* SVG Circle */}
            <div className="relative w-32 h-32 flex-shrink-0">
              <svg className="w-full h-full transform -rotate-90" viewBox="0 0 80 80">
                <circle cx="40" cy="40" r={radius} className="fill-none stroke-blue-50" strokeWidth="8" />
                <circle 
                  cx="40" cy="40" r={radius} 
                  className="fill-none stroke-[#0B2163]" 
                  strokeWidth="8"
                  strokeDasharray={circumference}
                  strokeDashoffset={strokeDashoffset}
                  strokeLinecap="round"
                />
              </svg>
              <div className="absolute inset-0 flex flex-col items-center justify-center">
                <span className="text-2xl font-black text-gray-900">{percentage}%</span>
                <span className="text-[10px] text-gray-500 font-semibold text-center leading-tight mt-1">Overall<br/>Progress</span>
              </div>
            </div>

            {/* Stats List */}
            <div className="flex-1 ml-6 space-y-4">
              <div>
                <p className="text-xs font-semibold text-gray-400 mb-1">Total Videos</p>
                <p className="font-bold text-gray-900">{analytics?.videoProgress?.total ?? 0}</p>
              </div>
              <div className="w-full h-px bg-gray-100"></div>
              <div>
                <p className="text-xs font-semibold text-gray-400 mb-1">Completed</p>
                <p className="font-bold text-gray-900">{analytics?.videoProgress?.watched ?? 0}</p>
              </div>
              <div className="w-full h-px bg-gray-100"></div>
              <div>
                <p className="text-xs font-semibold text-gray-400 mb-1">Remaining</p>
                <p className="font-bold text-gray-900">{analytics?.videoProgress?.remaining ?? 0}</p>
              </div>
            </div>
          </div>
        </div>
      </div>

      {/* Monthly Progress */}
      <div className="mb-8">
        <div className="flex justify-between items-center mb-4">
          <h3 className="font-bold text-gray-900">Monthly Progress (August)</h3>
          <button className="text-blue-600 font-bold text-xs hover:underline">View All</button>
        </div>
        
        <div className="flex gap-4 overflow-x-auto pb-4 hide-scrollbar">
          {monthlyProgress.map((m, i) => (
            <div 
              key={i} 
              className={`flex-shrink-0 w-[120px] rounded-2xl p-4 flex flex-col items-center justify-center border transition-all ${
                m.active 
                  ? 'bg-[#0B2163] text-white border-[#0B2163] shadow-lg shadow-blue-900/20 scale-105' 
                  : 'bg-white text-gray-900 border-gray-100 shadow-sm'
              }`}
            >
              <span className={`font-bold mb-1 ${m.active ? 'text-white' : 'text-gray-900'}`}>{m.month}</span>
              <span className={`text-[10px] font-semibold mb-3 ${m.active ? 'text-blue-200' : 'text-gray-400'}`}>
                {m.videos} Videos
              </span>
              <span className="font-bold text-sm mb-2">{m.progress}%</span>
              <div className={`w-full h-1 rounded-full ${m.active ? 'bg-blue-800' : 'bg-gray-100'}`}>
                <div 
                  className={`h-full rounded-full ${m.active ? 'bg-blue-400' : 'bg-blue-600'}`} 
                  style={{ width: `${m.progress}%` }}
                ></div>
              </div>
            </div>
          ))}
        </div>
      </div>

      {/* 2-Column Section: Recently Added & Continue Watching */}
      <div className="grid grid-cols-1 xl:grid-cols-2 gap-8 mb-8">
        
        {/* Recently Added */}
        <div className="bg-white rounded-3xl p-6 border border-gray-100 shadow-sm">
          <div className="flex justify-between items-center mb-6">
            <h3 className="font-bold text-gray-900">Recently Added</h3>
            <button className="text-blue-600 font-bold text-xs hover:underline">View All</button>
          </div>
          
          <div className="space-y-4">
            {recentlyAdded.map((p, i) => (
              <div key={i} className="flex items-center gap-4 p-2 hover:bg-gray-50 rounded-xl transition-colors cursor-pointer">
                <div className="w-24 h-14 bg-gray-900 rounded-lg relative overflow-hidden flex-shrink-0 flex items-center justify-center">
                  <div className="absolute inset-0 bg-blue-600/20 mix-blend-overlay"></div>
                  <PlayIcon className="w-6 h-6 text-white opacity-80" />
                </div>
                <div className="flex-1 min-w-0">
                  <h4 className="font-bold text-sm text-gray-900 truncate mb-1">{p.title}</h4>
                  <p className="text-xs font-semibold text-gray-400">{p.totalVideos || 0} Videos</p>
                </div>
                <div className="bg-amber-100 text-amber-600 text-[10px] font-bold px-3 py-1 rounded-full uppercase tracking-wider">
                  New
                </div>
              </div>
            ))}
            {recentlyAdded.length === 0 && (
              <div className="text-sm text-gray-400 py-4 text-center font-medium">No recent programs.</div>
            )}
          </div>
        </div>

        {/* Continue Watching */}
        <div className="bg-white rounded-3xl p-6 border border-gray-100 shadow-sm">
          <div className="flex justify-between items-center mb-6">
            <h3 className="font-bold text-gray-900">Continue Watching</h3>
            <button className="text-blue-600 font-bold text-xs hover:underline">View All</button>
          </div>

          <div className="space-y-4">
            {continueWatching.map((v, i) => {
              const prog = v.isCompleted ? 100 : (v.watchPercent || 0);
              return (
                <div key={i} className="flex items-center gap-4 p-2 hover:bg-gray-50 rounded-xl transition-colors cursor-pointer">
                  <div className="w-24 h-14 bg-[#0B2163] rounded-lg relative overflow-hidden flex-shrink-0 flex items-center justify-center">
                    <div className="absolute inset-0 opacity-20" style={{ backgroundImage: 'radial-gradient(circle at 2px 2px, white 1px, transparent 0)', backgroundSize: '8px 8px' }}></div>
                    <PlayCircle className="w-6 h-6 text-white" />
                  </div>
                  <div className="flex-1 min-w-0">
                    <h4 className="font-bold text-sm text-gray-900 truncate mb-1">{v.title}</h4>
                    <div className="flex items-center justify-between mb-2">
                      <p className="text-[10px] font-semibold text-gray-400">{v.duration || '00:00'}</p>
                      <span className="text-[10px] font-bold text-gray-900">{prog}%</span>
                    </div>
                    <div className="h-1 bg-gray-100 rounded-full w-full">
                      <div className="h-full bg-blue-600 rounded-full" style={{ width: `${prog}%` }}></div>
                    </div>
                  </div>
                  <button className="p-2 text-gray-400 hover:text-gray-900 transition-colors">
                    <MoreVertical className="w-5 h-5" />
                  </button>
                </div>
              );
            })}
            {continueWatching.length === 0 && (
              <div className="text-sm text-gray-400 py-4 text-center font-medium">Start watching a video to see it here!</div>
            )}
          </div>
        </div>

      </div>

      {/* Bottom Stats Row */}
      <div className="grid grid-cols-2 md:grid-cols-4 gap-4">
        
        <div className="bg-white rounded-2xl p-5 border border-gray-100 shadow-sm flex flex-col md:flex-row items-start md:items-center gap-4">
          <div className="w-12 h-12 rounded-full bg-blue-50 flex items-center justify-center text-blue-600 flex-shrink-0">
            <PlayCircle className="w-6 h-6" />
          </div>
          <div>
            <h4 className="text-xl font-black text-gray-900">{analytics?.videoProgress?.watched ?? 0}</h4>
            <p className="text-[10px] font-semibold text-gray-500 uppercase tracking-wider">Videos Completed</p>
          </div>
        </div>

        <div className="bg-white rounded-2xl p-5 border border-gray-100 shadow-sm flex flex-col md:flex-row items-start md:items-center gap-4">
          <div className="w-12 h-12 rounded-full bg-green-50 flex items-center justify-center text-green-500 flex-shrink-0">
            <Clock className="w-6 h-6" />
          </div>
          <div>
            <h4 className="text-xl font-black text-gray-900">{hoursLearned}</h4>
            <p className="text-[10px] font-semibold text-gray-500 uppercase tracking-wider">Hours Learned</p>
          </div>
        </div>

        <div className="bg-white rounded-2xl p-5 border border-gray-100 shadow-sm flex flex-col md:flex-row items-start md:items-center gap-4">
          <div className="w-12 h-12 rounded-full bg-orange-50 flex items-center justify-center text-orange-500 flex-shrink-0">
            <Flame className="w-6 h-6" />
          </div>
          <div>
            <h4 className="text-xl font-black text-gray-900">{streak}</h4>
            <p className="text-[10px] font-semibold text-gray-500 uppercase tracking-wider">Day Streak</p>
          </div>
        </div>

        <div className="bg-white rounded-2xl p-5 border border-gray-100 shadow-sm flex flex-col md:flex-row items-start md:items-center gap-4">
          <div className="w-12 h-12 rounded-full bg-purple-50 flex items-center justify-center text-purple-600 flex-shrink-0">
            <Award className="w-6 h-6" />
          </div>
          <div>
            <h4 className="text-xl font-black text-gray-900">{certificates}</h4>
            <p className="text-[10px] font-semibold text-gray-500 uppercase tracking-wider">Certificates Earned</p>
          </div>
        </div>

      </div>

    </div>
  );
}
