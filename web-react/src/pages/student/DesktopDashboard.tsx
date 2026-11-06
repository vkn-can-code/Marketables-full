import React, { useEffect, useState } from 'react';
import { studentApi } from '../../services/api';
import { PlayCircle, Play, MoreVertical, Clock, Flame, Award, Calendar, BookOpen, Activity, AlertCircle, BarChart2 } from 'lucide-react';
import { useNavigate } from 'react-router-dom';

export default function DesktopDashboard() {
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
    ]).then(([dashData, progs]) => {
      setAnalytics(dashData.analytics);
      setPrograms(progs);
      setLoading(false);
    }).catch(err => {
      console.error('Failed to load dashboard data', err);
      setLoading(false);
    });
  }, []);

  if (loading) {
    return (
      <div className="p-8 flex justify-center items-center h-full">
        <div className="animate-spin rounded-full h-8 w-8 border-b-2 border-brand-primary"></div>
      </div>
    );
  }

  const currentProgram = programs.find(p => !p.isLocked) || null;
  const percentage = analytics?.videoProgress?.percentage ?? 0;
  
  // SVG Math
  const radius = 36;
  const circumference = 2 * Math.PI * radius;
  const strokeDashoffset = circumference - (percentage / 100) * circumference;

  const monthlyProgress = programs.map(p => ({
    month: p.monthName ? p.monthName.substring(0, 3) : 'Mth',
    videos: p.totalVideos || 0,
    progress: p.progressPercentage || 0,
    active: currentProgram ? p.id === currentProgram.id : false
  }));

  const maxVideos = Math.max(...monthlyProgress.map(m => m.videos), 10);

  return (
    <div className="bg-[#F8FAFC] min-h-screen text-gray-800 font-sans p-8 overflow-y-auto custom-scrollbar">
      {/* Header */}
      <div className="flex items-center justify-between mb-8">
        <div>
          <h1 className="text-3xl font-black text-gray-900 tracking-tight flex items-center gap-2">
            Welcome back, <span className="text-brand-primary drop-shadow-sm">{userFullName.split(' ')[0]}</span>! <span className="animate-wave origin-bottom-right inline-block">👋</span>
          </h1>
          <p className="text-gray-500 font-medium mt-1">Here is what's happening with your learning journey.</p>
        </div>
      </div>

      {/* Face Registration Request Alert */}
      {initialUser && initialUser.isFaceEnrolled === false && (
        <div className="mb-8 bg-gradient-to-r from-brand-primary/10 to-brand-primary/5 rounded-2xl p-6 border border-brand-primary/30 flex items-center justify-between shadow-sm">
          <div className="flex items-center gap-4">
            <div className="w-12 h-12 bg-white rounded-full flex items-center justify-center text-brand-primary shadow-sm border border-brand-primary/20">
              <AlertCircle className="w-6 h-6" />
            </div>
            <div>
              <h2 className="text-lg font-black text-gray-900">Complete Your Setup</h2>
              <p className="text-gray-600 font-medium text-sm">You haven't registered your face yet. This is required for secure access.</p>
            </div>
          </div>
          <button onClick={() => navigate('/login')} className="bg-brand-primary text-brand-darkest hover:bg-brand-primary/90 px-6 py-3 rounded-xl font-bold shadow-md transition-all">
            Register Face Now
          </button>
        </div>
      )}

      {/* Main Grid: Left Column (Hero + Courses) | Right Column (Analytics) */}
      <div className="grid grid-cols-12 gap-8">
        
        {/* LEFT COLUMN */}
        <div className="col-span-12 xl:col-span-8 flex flex-col gap-8">
          
          {/* Current Program Hero */}
          <div className="bg-gradient-to-br from-[#0a1949] to-[#142c73] rounded-[2rem] p-8 md:p-10 relative overflow-hidden shadow-xl border border-[#1a388a]">
            {/* Abstract Backgrounds */}
            <div className="absolute -right-20 -top-20 w-80 h-80 bg-brand-primary/20 rounded-full blur-3xl pointer-events-none"></div>
            <div className="absolute -bottom-20 left-10 w-60 h-60 bg-blue-500/20 rounded-full blur-3xl pointer-events-none"></div>
            
            <div className="relative z-10 flex flex-col justify-between h-full">
              <div>
                <span className="inline-block px-4 py-1.5 bg-white/10 text-white text-xs font-black rounded-full mb-6 uppercase tracking-wider backdrop-blur-md border border-white/10">
                  Current Program
                </span>
                <h2 className="text-3xl md:text-5xl font-black text-white mb-4 leading-tight max-w-xl drop-shadow-md">
                  {currentProgram ? currentProgram.title : 'Explore Our Curriculum'}
                </h2>
                
                <div className="flex items-center gap-8 mb-8 text-blue-100/90 font-medium">
                  <div className="flex items-center gap-2">
                    <BookOpen className="w-5 h-5 text-brand-primary" />
                    <span>{currentProgram?.totalVideos ?? 0} Modules Total</span>
                  </div>
                  <div className="flex items-center gap-2">
                    <Award className="w-5 h-5 text-brand-primary" />
                    <span>{currentProgram?.completedVideos ?? 0} Modules Completed</span>
                  </div>
                </div>
              </div>
              
              <div>
                <div className="flex justify-between items-center mb-3">
                  <span className="text-white font-bold text-sm tracking-wide">Course Progress</span>
                  <span className="text-brand-primary font-black text-xl">{currentProgram?.progressPercentage ?? 0}%</span>
                </div>
                <div className="w-full h-3 bg-white/10 rounded-full overflow-hidden backdrop-blur-md border border-white/5">
                  <div 
                    className="h-full bg-gradient-to-r from-brand-primary to-[#d0e52b] rounded-full relative shadow-[0_0_10px_rgba(226,248,53,0.5)]"
                    style={{ width: `${currentProgram?.progressPercentage ?? 0}%` }}
                  >
                    <div className="absolute inset-0 bg-white/20 animate-pulse"></div>
                  </div>
                </div>
                
                <button 
                  onClick={() => currentProgram ? navigate('/student/program/' + currentProgram.id) : navigate('/student/courses')}
                  className="mt-8 bg-white text-[#0a1949] hover:bg-brand-primary hover:text-brand-darkest px-8 py-4 rounded-xl font-black transition-all shadow-lg flex items-center gap-2"
                >
                  <PlayCircle className="w-5 h-5" /> Continue Learning
                </button>
              </div>
            </div>
            
            {/* Decorative Illustration */}
            <div className="hidden lg:flex absolute right-10 bottom-0 h-full w-1/3 items-end justify-center pointer-events-none opacity-90">
              <div className="w-48 h-56 bg-white/5 rounded-t-3xl backdrop-blur-sm border border-white/10 relative flex flex-col items-center justify-end pb-8 shadow-2xl">
                <div className="w-32 h-32 bg-brand-primary/20 rounded-full flex items-center justify-center mb-4">
                  <Play className="w-12 h-12 text-brand-primary ml-2" />
                </div>
                <div className="w-24 h-2 bg-white/20 rounded-full"></div>
              </div>
            </div>
          </div>

          {/* Enrolled Courses / My Programs */}
          <div className="bg-white rounded-[2rem] p-8 border border-gray-100 shadow-sm">
            <div className="flex justify-between items-center mb-6">
              <h3 className="font-black text-2xl text-gray-900">My Programs</h3>
              <button onClick={() => navigate('/student/courses')} className="text-brand-primary bg-brand-primary/10 hover:bg-brand-primary/20 px-4 py-2 rounded-lg font-bold text-sm transition-colors">
                View All
              </button>
            </div>
            
            <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
              {programs.slice(0, 4).map((program, idx) => (
                <div 
                  key={idx}
                  onClick={() => !program.isLocked && navigate('/student/program/' + program.id)}
                  className={`p-6 rounded-2xl border transition-all ${program.isLocked ? 'bg-gray-50 border-gray-100 cursor-not-allowed opacity-75' : 'bg-white border-gray-100 hover:border-brand-primary/50 hover:shadow-lg cursor-pointer group'}`}
                >
                  <div className="flex justify-between items-start mb-4">
                    <div className={`w-12 h-12 rounded-xl flex items-center justify-center ${program.isLocked ? 'bg-gray-200 text-gray-400' : 'bg-brand-primary/10 text-brand-darkest group-hover:bg-brand-primary transition-colors'}`}>
                      {program.isLocked ? <div className="w-5 h-5 bg-gray-400 rounded-sm" /> : <BookOpen className="w-6 h-6" />}
                    </div>
                    {program.id === currentProgram?.id && (
                      <span className="bg-green-100 text-green-700 text-[10px] font-black uppercase px-2 py-1 rounded-md">Active</span>
                    )}
                  </div>
                  <h4 className="font-black text-gray-900 text-lg mb-1 line-clamp-1">{program.title}</h4>
                  <p className="text-gray-500 text-sm font-medium mb-4">{program.totalVideos || 0} Modules included</p>
                  
                  <div className="flex items-center gap-3">
                    <div className="flex-1 h-2 bg-gray-100 rounded-full overflow-hidden">
                      <div className={`h-full rounded-full ${program.isLocked ? 'bg-gray-300' : 'bg-brand-darkest'}`} style={{ width: `${program.progressPercentage || 0}%` }}></div>
                    </div>
                    <span className="text-xs font-bold text-gray-900">{program.progressPercentage || 0}%</span>
                  </div>
                </div>
              ))}
            </div>
          </div>
          
          {/* Monthly Progress Chart */}
          <div className="bg-white rounded-[2rem] p-8 border border-gray-100 shadow-sm">
            <div className="flex justify-between items-center mb-8">
              <h3 className="font-black text-2xl text-gray-900 flex items-center gap-2">
                <BarChart2 className="w-6 h-6 text-brand-primary" /> Monthly Progress
              </h3>
            </div>
            
            <div className="flex items-end justify-between h-48 gap-2">
              {monthlyProgress.map((m, idx) => (
                <div key={idx} className="flex-1 flex flex-col items-center gap-3 group">
                  <span className="text-xs font-bold text-gray-400 group-hover:text-brand-darkest transition-colors">{m.progress}%</span>
                  <div className="w-full max-w-[40px] h-32 bg-gray-50 rounded-xl relative overflow-hidden group-hover:shadow-inner">
                    <div 
                      className={`absolute bottom-0 left-0 right-0 rounded-xl transition-all duration-700 ease-out ${m.active ? 'bg-brand-primary shadow-[0_0_15px_rgba(226,248,53,0.5)]' : 'bg-blue-200 group-hover:bg-blue-300'}`}
                      style={{ height: `${m.progress}%` }}
                    ></div>
                  </div>
                  <span className={`text-sm font-bold ${m.active ? 'text-gray-900' : 'text-gray-400'}`}>{m.month}</span>
                </div>
              ))}
            </div>
          </div>

        </div>

        {/* RIGHT COLUMN */}
        <div className="col-span-12 xl:col-span-4 flex flex-col gap-8">
          
          {/* Progress Pie Chart */}
          <div className="bg-white rounded-[2rem] p-8 border border-gray-100 shadow-sm flex flex-col items-center text-center">
            <h3 className="font-black text-xl text-gray-900 mb-8 w-full text-left">Your Overall Progress</h3>
            
            <div className="relative w-48 h-48 flex-shrink-0 mb-6 group">
              <svg className="w-full h-full transform -rotate-90 drop-shadow-md transition-transform group-hover:scale-105" viewBox="0 0 80 80">
                <circle cx="40" cy="40" r={radius} className="fill-none stroke-gray-50" strokeWidth="8" />
                <circle 
                  cx="40" cy="40" r={radius} 
                  className="fill-none stroke-brand-primary transition-all duration-1000 ease-out" 
                  strokeWidth="8"
                  strokeDasharray={circumference}
                  strokeDashoffset={strokeDashoffset}
                  strokeLinecap="round"
                />
              </svg>
              <div className="absolute inset-0 flex flex-col items-center justify-center">
                <span className="text-4xl font-black text-gray-900">{percentage}%</span>
                <span className="text-xs text-gray-500 font-bold uppercase tracking-widest mt-1">Completed</span>
              </div>
            </div>

            <div className="w-full grid grid-cols-2 gap-4 mt-4">
              <div className="bg-gray-50 p-4 rounded-xl border border-gray-100">
                <p className="text-xs font-bold text-gray-400 uppercase mb-1">Watched</p>
                <p className="text-xl font-black text-gray-900">{analytics?.videoProgress?.watched ?? 0}</p>
              </div>
              <div className="bg-gray-50 p-4 rounded-xl border border-gray-100">
                <p className="text-xs font-bold text-gray-400 uppercase mb-1">Remaining</p>
                <p className="text-xl font-black text-gray-900">{analytics?.videoProgress?.remaining ?? 0}</p>
              </div>
            </div>
          </div>

          {/* Analytics Overview */}
          <div className="bg-white rounded-[2rem] p-8 border border-gray-100 shadow-sm">
            <h3 className="font-black text-xl text-gray-900 mb-6 flex items-center gap-2">
              <Activity className="w-5 h-5 text-brand-primary" /> Analytics
            </h3>
            
            <div className="space-y-6">
              <div className="flex items-center gap-4">
                <div className="w-12 h-12 bg-blue-50 text-blue-600 rounded-xl flex items-center justify-center">
                  <Clock className="w-6 h-6" />
                </div>
                <div>
                  <p className="text-sm font-bold text-gray-400">Total Screen Time</p>
                  <p className="text-lg font-black text-gray-900">{Math.floor((analytics?.screenTime?.totalSeconds || 0) / 3600)}h {Math.floor(((analytics?.screenTime?.totalSeconds || 0) % 3600) / 60)}m</p>
                </div>
              </div>
              
              <div className="w-full h-px bg-gray-100"></div>
              
              <div className="flex items-center gap-4">
                <div className="w-12 h-12 bg-green-50 text-green-600 rounded-xl flex items-center justify-center">
                  <Calendar className="w-6 h-6" />
                </div>
                <div>
                  <p className="text-sm font-bold text-gray-400">Active Days</p>
                  <p className="text-lg font-black text-gray-900">{analytics?.screenTime?.activeDays || 0} Days</p>
                </div>
              </div>
              
              <div className="w-full h-px bg-gray-100"></div>

              <div className="flex items-center gap-4">
                <div className="w-12 h-12 bg-orange-50 text-orange-600 rounded-xl flex items-center justify-center">
                  <Flame className="w-6 h-6" />
                </div>
                <div>
                  <p className="text-sm font-bold text-gray-400">Peak Active Hour</p>
                  <p className="text-lg font-black text-gray-900">{analytics?.screenTime?.peakHour || 'N/A'}</p>
                </div>
              </div>
            </div>
          </div>

          {/* Recent Activity */}
          <div className="bg-white rounded-[2rem] p-8 border border-gray-100 shadow-sm flex-1">
            <div className="flex justify-between items-center mb-6">
              <h3 className="font-black text-xl text-gray-900">Recent Activity</h3>
              <MoreVertical className="w-5 h-5 text-gray-400 cursor-pointer" />
            </div>
            
            <div className="space-y-6 relative before:absolute before:inset-0 before:ml-5 before:-translate-x-px md:before:mx-auto md:before:translate-x-0 before:h-full before:w-0.5 before:bg-gradient-to-b before:from-transparent before:via-gray-200 before:to-transparent">
              {analytics?.recentActivity?.length > 0 ? (
                analytics.recentActivity.map((activity: any, idx: number) => (
                  <div key={idx} className="relative flex items-center justify-between md:justify-normal md:odd:flex-row-reverse group is-active">
                    {/* Icon */}
                    <div className="flex items-center justify-center w-10 h-10 rounded-full border-4 border-white bg-blue-100 text-blue-600 shadow shrink-0 md:order-1 md:group-odd:-translate-x-1/2 md:group-even:translate-x-1/2 z-10">
                      <PlayCircle className="w-4 h-4" />
                    </div>
                    {/* Card */}
                    <div className="w-[calc(100%-4rem)] md:w-[calc(50%-2.5rem)] bg-gray-50 p-4 rounded-2xl border border-gray-100 shadow-sm group-hover:border-blue-200 group-hover:shadow-md transition-all">
                      <div className="flex items-center justify-between mb-1">
                        <h4 className="font-bold text-gray-900 text-sm line-clamp-1">{activity.videoTitle}</h4>
                      </div>
                      <p className="text-xs text-gray-500 font-medium">Played in {activity.programTitle}</p>
                    </div>
                  </div>
                ))
              ) : (
                <div className="text-center py-8 relative z-10 bg-white">
                  <div className="w-16 h-16 bg-gray-50 rounded-full flex items-center justify-center mx-auto mb-3">
                    <Clock className="w-6 h-6 text-gray-400" />
                  </div>
                  <p className="text-gray-500 font-medium text-sm">No recent activity found.<br/>Start watching to see it here!</p>
                </div>
              )}
            </div>
          </div>

        </div>
      </div>
    </div>
  );
}
