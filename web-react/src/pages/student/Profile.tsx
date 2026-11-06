import React, { useState, useEffect } from 'react';
import { User, Shield, Activity, RefreshCw } from 'lucide-react';
import { ThemedAlert, Toast } from '../../utils/alert';

export default function Profile() {
  const [profile, setProfile] = useState<any>(null);
  const [isEditing, setIsEditing] = useState(false);
  const [fullName, setFullName] = useState('');

  useEffect(() => {
    fetchProfile();
  }, []);

  const fetchProfile = async () => {
    try {
      const token = localStorage.getItem('token');
      const res = await fetch('/api/user/profile', {
        headers: { 'Authorization': `Bearer ${token}` }
      });
      const data = await res.json();
      setProfile(data);
      setFullName(data.fullName || '');
    } catch (err) {
      console.error('Failed to load profile', err);
    }
  };

  const handleSave = async () => {
    try {
      const token = localStorage.getItem('token');
      const res = await fetch('/api/user/profile', {
        method: 'PUT',
        headers: {
          'Authorization': `Bearer ${token}`,
          'Content-Type': 'application/json'
        },
        body: JSON.stringify({ fullName, email: profile?.email || '', phoneNumber: profile?.phoneNumber || '' })
      });
      
      const resData = await res.json();
      
      if (res.ok) {
        Toast.fire({ icon: 'success', title: 'Profile updated' });
        setIsEditing(false);
        
        // Update state immediately with the response data
        if (resData.user) {
          setProfile((prev: any) => ({ ...prev, ...resData.user }));
          setFullName(resData.user.fullName || '');
        }
        
        // Update local storage and notify layout
        const userStr = localStorage.getItem('user');
        let userObj = userStr ? JSON.parse(userStr) : {};
        userObj = { ...userObj, ...resData.user, fullName: resData.user.fullName };
        localStorage.setItem('user', JSON.stringify(userObj));
        window.dispatchEvent(new Event('profileUpdated'));
      } else {
        Toast.fire({ icon: 'error', title: resData.error || 'Failed to update profile' });
      }
    } catch (err) {
      Toast.fire({ icon: 'error', title: 'Failed to update profile' });
    }
  };

  if (!profile) {
    return <div className="p-8 text-center text-gray-500">Loading profile...</div>;
  }

  const limits = profile.loginLimits || { dailyUsed: 0, dailyLimit: 3, weeklyUsed: 0, weeklyLimit: 5 };
  const dailyRemaining = Math.max(0, limits.dailyLimit - limits.dailyUsed);
  const weeklyRemaining = Math.max(0, limits.weeklyLimit - limits.weeklyUsed);

  return (
    <div className="relative min-h-screen bg-gray-50 pb-32 overflow-hidden">
      {/* Premium Header Background */}
      <div className="absolute top-0 left-0 right-0 h-64 bg-gradient-to-br from-blue-700 via-blue-600 to-indigo-800 rounded-b-[40px] shadow-lg overflow-hidden">
        <div className="absolute inset-0 bg-[url('https://www.transparenttextures.com/patterns/cubes.png')] opacity-10 mix-blend-overlay"></div>
        <div className="absolute -top-24 -right-24 w-64 h-64 bg-white/10 blur-[50px] rounded-full"></div>
        <div className="absolute top-12 -left-12 w-48 h-48 bg-blue-400/20 blur-[40px] rounded-full"></div>
      </div>

      <div className="relative max-w-4xl mx-auto px-4 sm:px-8 pt-10">
        <h1 className="text-2xl md:text-3xl font-extrabold text-white mb-8 tracking-tight">My Profile</h1>
        
        {/* Profile Card */}
        <div className="bg-white/80 backdrop-blur-xl rounded-3xl border border-white p-6 shadow-[0_8px_30px_rgb(0,0,0,0.04)] relative z-10 mb-8 flex flex-col sm:flex-row sm:items-center justify-between gap-6">
          <div className="flex items-center gap-5">
            <div className="relative">
              <div className="w-20 h-20 rounded-2xl bg-gradient-to-br from-blue-50 to-indigo-50 flex items-center justify-center text-blue-600 text-3xl font-black border-2 border-white shadow-md">
                {profile.fullName && profile.fullName !== 'User' ? profile.fullName.charAt(0).toUpperCase() : 'S'}
              </div>
              <div className="absolute -bottom-1 -right-1 w-6 h-6 bg-green-500 border-2 border-white rounded-full flex items-center justify-center">
                <Shield className="w-3 h-3 text-white" />
              </div>
            </div>
            
              <div className="flex-1 min-w-0">
                {isEditing ? (
                  <input 
                    type="text" 
                    value={fullName} 
                    onChange={(e) => setFullName(e.target.value)} 
                    className="w-full text-xl font-bold border-b-2 border-blue-500 focus:outline-none bg-transparent text-gray-800 pb-1 mb-1 transition-colors"
                    placeholder="Enter your name"
                    autoFocus
                  />
                ) : (
                  <h2 className="text-xl sm:text-2xl font-extrabold text-gray-900 truncate">
                    {profile.fullName && profile.fullName !== 'User' ? profile.fullName : 'Student'}
                  </h2>
                )}
                <p className="text-blue-600 font-medium text-sm truncate">{profile.phoneNumber || profile.email}</p>
              </div>
          </div>
          
          <div className="flex w-full sm:w-auto">
            {isEditing ? (
              <div className="flex gap-2 w-full sm:w-auto">
                <button onClick={() => setIsEditing(false)} className="flex-1 sm:flex-none px-6 py-2.5 bg-gray-100 text-gray-600 hover:bg-gray-200 rounded-xl text-sm font-bold transition-colors">Cancel</button>
                <button onClick={handleSave} className="flex-1 sm:flex-none px-6 py-2.5 bg-blue-600 text-white rounded-xl text-sm font-bold shadow-md shadow-blue-600/20 hover:shadow-lg hover:-translate-y-0.5 transition-all">Save</button>
              </div>
            ) : (
              <button onClick={() => setIsEditing(true)} className="w-full sm:w-auto px-6 py-2.5 border-2 border-gray-100 hover:border-blue-100 hover:bg-blue-50 text-gray-700 hover:text-blue-700 rounded-xl text-sm font-bold transition-all shadow-sm">
                Edit Profile
              </button>
            )}
          </div>
        </div>
        
        {/* Info Section */}
        <div>
          <h3 className="text-lg font-extrabold text-gray-900 flex items-center gap-2 mb-4 px-2">
            <Activity className="w-5 h-5 text-blue-500" /> Security & Login Usage
          </h3>
          
          <div className="grid grid-cols-1 md:grid-cols-2 gap-4 sm:gap-6">
            {/* Daily Limits Card */}
            <div className="bg-white p-6 rounded-3xl border border-gray-100 shadow-sm hover:shadow-md transition-shadow relative overflow-hidden group">
              <div className="absolute -right-10 -bottom-10 w-32 h-32 bg-blue-50 rounded-full blur-3xl group-hover:bg-blue-100 transition-colors"></div>
              
              <div className="flex items-start justify-between mb-2 relative z-10">
                <p className="text-xs sm:text-sm font-bold text-gray-400 uppercase tracking-wider">Daily Logins Left</p>
                <div className={`px-2 py-1 rounded-md text-[10px] font-black ${dailyRemaining === 0 ? 'bg-red-100 text-red-600' : 'bg-green-100 text-green-600'}`}>
                  {dailyRemaining === 0 ? 'DEPLETED' : 'ACTIVE'}
                </div>
              </div>
              
              <div className="flex items-baseline gap-2 relative z-10 mb-6">
                <p className="text-5xl font-black text-gray-900 tracking-tighter">{dailyRemaining}</p>
                <p className="text-sm font-bold text-gray-400">/ {limits.dailyLimit}</p>
              </div>
              
              <div className="w-full bg-gray-100 h-2.5 rounded-full overflow-hidden relative z-10 shadow-inner">
                <div 
                  className={`h-full rounded-full transition-all duration-1000 ease-out ${dailyRemaining === 0 ? 'bg-gradient-to-r from-red-400 to-red-600' : 'bg-gradient-to-r from-blue-400 to-blue-600'}`} 
                  style={{ width: `${(limits.dailyUsed / limits.dailyLimit) * 100}%` }}
                ></div>
              </div>
              <p className="text-[11px] text-gray-400 mt-3 font-medium relative z-10 text-center bg-gray-50 py-1.5 rounded-lg border border-gray-100">
                Counter resets daily at midnight UTC
              </p>
            </div>
            
            {/* Weekly Limits Card */}
            <div className="bg-white p-6 rounded-3xl border border-gray-100 shadow-sm hover:shadow-md transition-shadow relative overflow-hidden group">
              <div className="absolute -right-10 -bottom-10 w-32 h-32 bg-indigo-50 rounded-full blur-3xl group-hover:bg-indigo-100 transition-colors"></div>
              
              <div className="flex items-start justify-between mb-2 relative z-10">
                <p className="text-xs sm:text-sm font-bold text-gray-400 uppercase tracking-wider">Weekly Logins Left</p>
                <div className={`px-2 py-1 rounded-md text-[10px] font-black ${weeklyRemaining === 0 ? 'bg-red-100 text-red-600' : 'bg-blue-100 text-blue-600'}`}>
                  {weeklyRemaining === 0 ? 'DEPLETED' : 'ACTIVE'}
                </div>
              </div>
              
              <div className="flex items-baseline gap-2 relative z-10 mb-6">
                <p className="text-5xl font-black text-gray-900 tracking-tighter">{weeklyRemaining}</p>
                <p className="text-sm font-bold text-gray-400">/ {limits.weeklyLimit}</p>
              </div>
              
              <div className="w-full bg-gray-100 h-2.5 rounded-full overflow-hidden relative z-10 shadow-inner">
                <div 
                  className={`h-full rounded-full transition-all duration-1000 ease-out ${weeklyRemaining === 0 ? 'bg-gradient-to-r from-red-400 to-red-600' : 'bg-gradient-to-r from-indigo-400 to-indigo-600'}`} 
                  style={{ width: `${(limits.weeklyUsed / limits.weeklyLimit) * 100}%` }}
                ></div>
              </div>
              <p className="text-[11px] text-gray-400 mt-3 font-medium relative z-10 text-center bg-gray-50 py-1.5 rounded-lg border border-gray-100">
                Counter resets every Sunday at midnight UTC
              </p>
            </div>
          </div>
        </div>
      </div>
    </div>
  );
}
