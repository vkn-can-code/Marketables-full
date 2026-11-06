import React, { useEffect, useState } from 'react';
import { studentApi } from '../../services/api';
import { PlayCircle, Play, Clock, Flame, Award } from 'lucide-react';
import { useNavigate } from 'react-router-dom';

export default function MobileDashboard() {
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
      <div className="p-8 flex justify-center items-center min-h-[60vh]">
        <div className="animate-spin rounded-full h-8 w-8 border-b-2 border-blue-600"></div>
      </div>
    );
  }

  const currentProgram = programs.find(p => !p.isLocked) || programs[0] || null;

  // Stats
  const hoursLearned = analytics?.totalScreenTimeSec ? (analytics.totalScreenTimeSec / 3600).toFixed(1) : '0';
  const streak = analytics?.videoProgress?.streak || 0;
  const certificates = analytics?.videoProgress?.certificates || 0;

  // Donut Progress Ring calculations
  const percentage = analytics?.videoProgress?.completionPercentage || 0;
  const radius = 32;
  const circumference = 2 * Math.PI * radius;
  const strokeDashoffset = circumference - (percentage / 100) * circumference;

  const firstName = userFullName.split(' ')[0] || 'Student';
  const userInitial = firstName.charAt(0).toUpperCase() || 'S';

  const handleResume = () => {
    if (!currentProgram) return;
    const savedVideoId = localStorage.getItem(`last_played_video_${currentProgram.id}`) || localStorage.getItem('last_played_video_global');
    if (savedVideoId) {
      navigate(`/student/video/${savedVideoId}`);
    } else {
      navigate(`/student/program/${currentProgram.id}`);
    }
  };

  return (
    <div className="bg-[#F8FAFC] min-h-screen text-slate-800 font-sans pb-24">
      {/* Blue Hero Header Container - Matches Screenshot 1 */}
      <div className="bg-gradient-to-b from-[#1859eb] to-[#2563eb] text-white pt-6 pb-6 px-4 rounded-b-[2.5rem] shadow-lg shadow-blue-500/10">
        
        {/* Top Greeting Row */}
        <div className="flex items-center justify-between px-1">
          <div>
            <p className="text-[10px] font-black tracking-widest text-blue-200 uppercase mb-0.5">
              WELCOME BACK
            </p>
            <h1 className="text-2xl font-black text-white tracking-tight flex items-center gap-1.5">
              {firstName} <span>👋</span>
            </h1>
          </div>

          {/* Translucent Avatar Circle */}
          <div className="w-12 h-12 rounded-full bg-white/20 backdrop-blur-sm border border-white/25 text-white font-black text-lg flex items-center justify-center shadow-inner">
            {userInitial}
          </div>
        </div>

        {/* CURRENT PROGRAM Floating Card */}
        <div className="mt-5 bg-white rounded-3xl p-5 shadow-xl text-slate-800 relative border border-white/20">
          <div className="flex items-center justify-between">
            <span className="bg-blue-50 text-blue-600 text-[10px] font-black tracking-wider px-3 py-1 rounded-full uppercase inline-block">
              CURRENT PROGRAM
            </span>

            {/* Circular Play Button */}
            <button 
              onClick={handleResume}
              className="w-10 h-10 rounded-full bg-white shadow-md flex items-center justify-center text-blue-600 hover:scale-105 active:scale-95 transition-transform cursor-pointer border border-slate-100"
              title="Resume program"
            >
              <Play className="w-4 h-4 fill-current translate-x-0.5" />
            </button>
          </div>

          {/* Program Title */}
          <h2 
            onClick={handleResume}
            className="text-xl font-black text-slate-900 mt-4 mb-3 tracking-tight leading-tight cursor-pointer hover:text-blue-600 transition-colors"
          >
            {currentProgram?.title || 'Welcome to Your Learning Journey!'}
          </h2>

          {/* Metadata Badges Pill */}
          <div className="inline-flex items-center gap-3 bg-slate-50 border border-slate-100 rounded-full px-3.5 py-1.5 mb-4 text-xs font-bold text-slate-600">
            <div className="flex items-center gap-1.5 text-blue-600">
              <PlayCircle className="w-4 h-4 text-blue-600" />
              <span>{currentProgram?.totalVideos || 0} Videos</span>
            </div>
            <span className="text-slate-300">•</span>
            <div className="flex items-center gap-1.5 text-amber-600">
              <Award className="w-4 h-4 text-amber-500" />
              <span>{currentProgram?.completedVideos || 0} Done</span>
            </div>
          </div>

          {/* Progress Bar Row */}
          <div className="flex items-center gap-3">
            <div className="flex-1 h-2 bg-slate-100 rounded-full overflow-hidden">
              <div 
                className="h-full bg-blue-600 rounded-full transition-all duration-700 ease-out" 
                style={{ width: `${currentProgram?.progressPercentage ?? 0}%` }}
              />
            </div>
            <span className="text-sm font-black text-blue-600 shrink-0">
              {currentProgram?.progressPercentage ?? 0}%
            </span>
          </div>
        </div>

      </div>

      {/* Main Content Body */}
      <div className="px-4 pt-5 space-y-5">
        
        {/* "Your Progress" Card - Matches Screenshot 1 */}
        <div className="bg-white rounded-3xl p-5 sm:p-6 shadow-sm border border-slate-100/90">
          <div className="mb-4">
            <h3 className="text-base font-black text-slate-900 tracking-tight">Your Progress</h3>
            <p className="text-[10px] font-bold text-slate-400 uppercase tracking-wider mt-0.5">OVERALL STATS</p>
          </div>

          <div className="flex items-center justify-between gap-4">
            {/* Donut Progress Ring */}
            <div className="relative w-28 h-28 shrink-0 flex items-center justify-center">
              <svg className="w-full h-full transform -rotate-90" viewBox="0 0 80 80">
                <circle cx="40" cy="40" r={radius} className="fill-none stroke-slate-100" strokeWidth="8" />
                <circle 
                  cx="40" cy="40" r={radius} 
                  className="fill-none stroke-blue-600 transition-all duration-1000 ease-out" 
                  strokeWidth="8"
                  strokeDasharray={circumference}
                  strokeDashoffset={strokeDashoffset}
                  strokeLinecap="round"
                />
              </svg>
              <div className="absolute inset-0 flex flex-col items-center justify-center">
                <span className="text-xl font-black text-slate-900 tracking-tight">{percentage}%</span>
                <span className="text-[9px] font-black text-slate-400 uppercase tracking-widest mt-0.5">DONE</span>
              </div>
            </div>

            {/* Right Stats Column */}
            <div className="flex-1 space-y-2.5">
              <div className="bg-slate-50/90 rounded-2xl p-3 flex items-center justify-between border border-slate-100/80">
                <span className="text-[10px] font-extrabold text-slate-400 uppercase tracking-wider">TOTAL</span>
                <span className="text-base font-black text-slate-900">{analytics?.videoProgress?.total ?? 0}</span>
              </div>
              <div className="bg-blue-50/80 rounded-2xl p-3 flex items-center justify-between border border-blue-100/60">
                <span className="text-[10px] font-extrabold text-blue-600 uppercase tracking-wider">COMPLETED</span>
                <span className="text-base font-black text-blue-600">{analytics?.videoProgress?.watched ?? 0}</span>
              </div>
            </div>
          </div>
        </div>

        {/* Bottom 2-Column Stats Cards (Hours Learned, Day Streak, etc.) */}
        <div className="grid grid-cols-2 gap-3.5">
          {/* Hours Learned */}
          <div className="bg-white rounded-2xl p-4 border border-slate-100 shadow-sm flex items-center gap-3">
            <div className="w-10 h-10 rounded-full bg-blue-50 text-blue-600 flex items-center justify-center shrink-0">
              <Clock className="w-5 h-5" />
            </div>
            <div className="min-w-0">
              <h4 className="text-base font-black text-slate-900 leading-tight">{hoursLearned} hrs</h4>
              <p className="text-[9px] font-bold text-slate-400 uppercase tracking-wider mt-0.5 truncate">Hours Learned</p>
            </div>
          </div>

          {/* Day Streak */}
          <div className="bg-white rounded-2xl p-4 border border-slate-100 shadow-sm flex items-center gap-3">
            <div className="w-10 h-10 rounded-full bg-emerald-50 text-emerald-600 flex items-center justify-center shrink-0">
              <Flame className="w-5 h-5" />
            </div>
            <div className="min-w-0">
              <h4 className="text-base font-black text-slate-900 leading-tight">{streak} Days</h4>
              <p className="text-[9px] font-bold text-slate-400 uppercase tracking-wider mt-0.5 truncate">Day Streak</p>
            </div>
          </div>

          {/* Certificates */}
          <div className="bg-white rounded-2xl p-4 border border-slate-100 shadow-sm flex items-center gap-3">
            <div className="w-10 h-10 rounded-full bg-purple-50 text-purple-600 flex items-center justify-center shrink-0">
              <Award className="w-5 h-5" />
            </div>
            <div className="min-w-0">
              <h4 className="text-base font-black text-slate-900 leading-tight">{certificates}</h4>
              <p className="text-[9px] font-bold text-slate-400 uppercase tracking-wider mt-0.5 truncate">Certificates</p>
            </div>
          </div>

          {/* Remaining */}
          <div className="bg-white rounded-2xl p-4 border border-slate-100 shadow-sm flex items-center gap-3">
            <div className="w-10 h-10 rounded-full bg-amber-50 text-amber-600 flex items-center justify-center shrink-0">
              <PlayCircle className="w-5 h-5" />
            </div>
            <div className="min-w-0">
              <h4 className="text-base font-black text-slate-900 leading-tight">{analytics?.videoProgress?.remaining ?? 0}</h4>
              <p className="text-[9px] font-bold text-slate-400 uppercase tracking-wider mt-0.5 truncate">Remaining</p>
            </div>
          </div>
        </div>

      </div>
    </div>
  );
}
