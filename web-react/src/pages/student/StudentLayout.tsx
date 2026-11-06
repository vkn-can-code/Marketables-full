import React, { useState, useEffect, useRef } from 'react';
import { Outlet, NavLink, useLocation } from 'react-router-dom';
import { studentApi } from '../../services/api';
import { 
  Home,
  Box,
  LayoutDashboard,
  Award,
  Download,
  Calendar,
  FileText,
  Settings,
  HelpCircle,
  LogOut,
  Search,
  Bell,
  Crown,
  Menu,
  X,
  Check,
  User,
  AlertTriangle
} from 'lucide-react';
import Modal from '../../components/Modal';

interface StudentLayoutProps {
  onLogout: () => void;
}

export default function StudentLayout({ onLogout }: StudentLayoutProps) {
  const location = useLocation();
  const [isProfileMenuOpen, setIsProfileMenuOpen] = useState(false);
  const profileMenuRef = useRef<HTMLDivElement>(null);
  
  const [isLogoutModalOpen, setIsLogoutModalOpen] = useState(false);
  const [profileData, setProfileData] = useState<any>(null);

  const [user, setUser] = useState(() => {
    const userStr = localStorage.getItem('user');
    return userStr ? JSON.parse(userStr) : null;
  });

  const handleOpenLogout = async () => {
    setIsLogoutModalOpen(true);
    try {
      const token = localStorage.getItem('token');
      const res = await fetch('/api/user/profile', {
        headers: { 'Authorization': `Bearer ${token}` }
      });
      const data = await res.json();
      setProfileData(data);
    } catch (err) {
      console.error('Failed to fetch profile for logout', err);
    }
  };

  useEffect(() => {
    const handleClickOutside = (event: MouseEvent) => {
      if (profileMenuRef.current && !profileMenuRef.current.contains(event.target as Node)) {
        setIsProfileMenuOpen(false);
      }
    };
    document.addEventListener('mousedown', handleClickOutside);
    
    const handleStorageChange = () => {
      const userStr = localStorage.getItem('user');
      setUser(userStr ? JSON.parse(userStr) : null);
    };
    window.addEventListener('profileUpdated', handleStorageChange);
    
    return () => {
      document.removeEventListener('mousedown', handleClickOutside);
      window.removeEventListener('profileUpdated', handleStorageChange);
    };
  }, []);

  const navItems = [
    { icon: LayoutDashboard, label: 'Dashboard', path: '/student/dashboard' },
    { icon: Box, label: 'Courses', path: '/student/courses' },
    { icon: User, label: 'Profile', path: '/student/profile' },
  ];

  const rawFullName = user?.fullName || user?.email || 'Adithyan V D';
  const fullName = rawFullName === 'User' ? 'Student' : rawFullName;
  const role = user?.role || 'Student';

  // Global Anti-Piracy Obfuscation for Student Portal (kept from original)
  React.useEffect(() => {
    const preventContextMenu = (e: MouseEvent) => e.preventDefault();
    const preventShortcuts = (e: KeyboardEvent) => {
      if (
        e.key === 'F12' || 
        (e.ctrlKey && e.shiftKey && (e.key === 'I' || e.key === 'J' || e.key === 'i' || e.key === 'j')) ||
        (e.ctrlKey && (e.key === 'U' || e.key === 'u'))
      ) {
        e.preventDefault();
      }
    };
    document.addEventListener('contextmenu', preventContextMenu);
    document.addEventListener('keydown', preventShortcuts);
    return () => {
      document.removeEventListener('contextmenu', preventContextMenu);
      document.removeEventListener('keydown', preventShortcuts);
    };
  }, []);

  // Helper to compute initials (e.g., "Adwayth" -> "AD", "Adithyan V D" -> "AD")
  const getInitials = (name: string) => {
    if (!name) return 'ST';
    const parts = name.trim().split(/\s+/);
    if (parts.length >= 2) {
      return (parts[0][0] + parts[1][0]).toUpperCase();
    }
    return (name.slice(0, 2)).toUpperCase();
  };

  return (
    <div className="flex h-screen bg-[#F8FAFC] font-sans overflow-hidden">
      {/* Sidebar — always visible on desktop, hidden on mobile */}
      <aside className={`${location.pathname.startsWith('/student/video') ? 'hidden' : 'hidden md:flex'} relative w-64 h-full bg-white border-r border-gray-100 flex-col flex-shrink-0 z-50 transition-transform duration-300`}>
        <div className="h-20 flex items-center px-6 border-b border-gray-100">
          <div className="flex items-center h-10 w-full cursor-pointer" onClick={() => window.location.href='/student/dashboard'}>
            <img src="/Marketable.png" alt="Marketable Logo" className="h-full w-auto object-contain" />
          </div>
        </div>

        {/* Navigation */}
        <nav className="flex-1 px-4 py-4 space-y-1 overflow-y-auto custom-scrollbar">
          {navItems.map((item) => {
            const isActive = location.pathname.startsWith(item.path) || (item.label === 'Courses' && location.pathname.startsWith('/student/program'));
            
            return (
              <NavLink
                key={item.path}
                to={item.path}
                className={`flex items-center gap-3 px-4 py-3 rounded-lg font-medium transition-all ${
                  isActive 
                    ? 'bg-blue-50 text-blue-700' 
                    : 'text-gray-600 hover:bg-gray-50 hover:text-gray-900'
                }`}
              >
                <item.icon size={20} strokeWidth={isActive ? 2.5 : 2} className={isActive ? 'text-blue-700' : 'text-gray-400 group-hover:text-gray-600'} />
                <span className="text-[14px]">{item.label}</span>
              </NavLink>
            );
          })}
          
          <button 
            onClick={handleOpenLogout}
            className="flex items-center gap-3 px-4 py-3 mt-2 rounded-lg font-medium text-gray-600 hover:bg-red-50 hover:text-red-600 w-full transition-all group"
          >
            <LogOut size={20} strokeWidth={2} className="text-gray-400 group-hover:text-red-500" />
            <span className="text-[14px]">Logout</span>
          </button>
        </nav>
      </aside>

      {/* Mobile Bottom Navigation Bar - Clean Native App Style matching screenshots */}
      <nav className="md:hidden fixed bottom-0 left-0 right-0 z-50 bg-white/95 backdrop-blur-md border-t border-slate-200/80 shadow-[0_-4px_20px_rgba(0,0,0,0.06)] safe-bottom">
        <div className="flex items-center justify-around h-16 px-1">
          {navItems.map((item) => {
            const isActive = location.pathname.startsWith(item.path) || (item.label === 'Courses' && location.pathname.startsWith('/student/program'));
            
            return (
              <NavLink
                key={item.path}
                to={item.path}
                className="flex flex-col items-center justify-center flex-1 h-full gap-1 pt-1"
              >
                <div className={`transition-colors duration-200 ${isActive ? 'text-blue-600' : 'text-slate-400'}`}>
                  <item.icon size={22} strokeWidth={isActive ? 2.5 : 2} />
                </div>
                <span className={`text-[10px] transition-colors duration-200 ${isActive ? 'text-blue-600 font-bold' : 'text-slate-500 font-medium'}`}>
                  {item.label}
                </span>
              </NavLink>
            );
          })}

          <button
            onClick={handleOpenLogout}
            className="flex flex-col items-center justify-center flex-1 h-full gap-1 pt-1 text-slate-500 hover:text-red-600 transition-colors"
          >
            <div className="text-slate-400 hover:text-red-500 transition-colors">
              <LogOut size={22} strokeWidth={2} />
            </div>
            <span className="text-[10px] font-medium">Logout</span>
          </button>
        </div>
      </nav>

      {/* Main Content Area */}
      <div className="flex-1 flex flex-col min-w-0 overflow-hidden pb-16 md:pb-0">
        {/* Top Header */}
        <header className={`h-14 sm:h-20 bg-white border-b border-gray-100 flex items-center justify-between px-4 sm:px-8 flex-shrink-0 z-10 ${location.pathname.startsWith('/student/video') ? 'hidden' : ''}`}>
          {/* Logo & Search */}
          <div className="flex items-center gap-3 sm:gap-4 flex-1 min-w-0">
            {/* Brand Logo */}
            <div 
              className="flex items-center justify-center h-8 sm:h-9 cursor-pointer shrink-0"
              onClick={() => window.location.href='/student/dashboard'}
            >
              <img src="/Marketable.png" alt="Marketable Logo" className="h-7 sm:h-9 w-auto object-contain" />
            </div>

            {/* Search Input (hidden on mobile, visible on desktop) */}
            <div className="relative flex-1 max-w-xs md:max-w-md hidden md:block ml-4">
              <Search className="absolute left-3 top-1/2 -translate-y-1/2 text-gray-400" size={16} />
              <input 
                type="text" 
                placeholder="Search for courses, modules, videos..." 
                className="w-full pl-9 pr-14 py-2 bg-slate-50 border border-slate-200/80 rounded-xl text-sm focus:outline-none focus:bg-white focus:border-blue-300 transition-all text-gray-700"
              />
              <div className="absolute right-2.5 top-1/2 -translate-y-1/2 flex items-center gap-0.5 text-[9px] text-gray-400 font-medium">
                <span className="px-1 py-0.5 border border-gray-200 rounded bg-white leading-none">Ctrl</span>
                <span>/</span>
              </div>
            </div>
          </div>

          {/* Right Header: Notification Bell (hidden on mobile) + Avatar */}
          <div className="flex items-center gap-3 sm:gap-4 shrink-0">
            <button className="hidden md:flex p-2 text-gray-400 hover:text-gray-600 rounded-full hover:bg-gray-50 transition-colors">
              <Bell size={18} />
            </button>

            <div className="hidden md:block h-6 w-px bg-slate-200"></div>

            <div className="relative" ref={profileMenuRef}>
              <div 
                className="flex items-center gap-2.5 cursor-pointer"
                onClick={() => setIsProfileMenuOpen(!isProfileMenuOpen)}
              >
                {/* Circular Avatar */}
                <div className="w-9 h-9 rounded-full bg-[#0284c7] text-white font-bold text-xs flex items-center justify-center shadow-sm">
                  {getInitials(fullName)}
                </div>
                <div className="hidden sm:block">
                  <p className="text-sm font-bold text-[#111111]">{fullName}</p>
                  <p className="text-[11px] text-gray-500 font-medium">{role}</p>
                </div>
              </div>

              {isProfileMenuOpen && (
                <div className="absolute right-0 mt-3 w-48 bg-white rounded-2xl shadow-xl border border-gray-100 z-50 overflow-hidden flex flex-col">
                  <div className="py-2">
                    <button 
                      onClick={() => {
                        setIsProfileMenuOpen(false);
                        window.location.href = '/student/profile';
                      }}
                      className="w-full text-left px-4 py-3 text-sm font-medium text-gray-700 hover:bg-gray-50 flex items-center gap-3"
                    >
                      <User size={18} className="text-gray-400" />
                      View Profile
                    </button>
                    <button 
                      onClick={() => {
                        setIsProfileMenuOpen(false);
                        handleOpenLogout();
                      }}
                      className="w-full text-left px-4 py-3 text-sm font-medium text-red-600 hover:bg-red-50 flex items-center gap-3"
                    >
                      <LogOut size={18} className="text-red-400" />
                      Logout
                    </button>
                  </div>
                </div>
              )}
            </div>
          </div>
        </header>

        {/* Logout Modal */}
        <Modal 
          isOpen={isLogoutModalOpen} 
          onClose={() => setIsLogoutModalOpen(false)} 
          title="Confirm Logout"
        >
          <div className="space-y-6">
            <div className="bg-red-50 p-4 rounded-xl border border-red-100 flex items-start gap-3">
              <AlertTriangle className="w-5 h-5 text-red-500 flex-shrink-0 mt-0.5" />
              <div>
                <p className="text-sm font-bold text-red-700">Are you sure you want to log out?</p>
                <p className="text-xs text-red-600 mt-1">
                  Logging back in will consume your daily and weekly login limits.
                </p>
              </div>
            </div>

            {profileData?.loginLimits && (
              <div className="bg-gray-50 p-4 rounded-xl border border-gray-200">
                <p className="text-sm font-bold text-gray-700 mb-3">Your Current Usage</p>
                <div className="space-y-3">
                  <div>
                    <div className="flex justify-between text-xs mb-1 font-medium">
                      <span className="text-gray-500">Daily Logins</span>
                      <span className="text-gray-700">{profileData.loginLimits.dailyLimit - profileData.loginLimits.dailyUsed} remaining</span>
                    </div>
                    <div className="w-full bg-gray-200 h-1.5 rounded-full overflow-hidden">
                      <div 
                        className={`h-full ${profileData.loginLimits.dailyLimit - profileData.loginLimits.dailyUsed === 0 ? 'bg-red-500' : 'bg-blue-500'}`} 
                        style={{ width: `${(profileData.loginLimits.dailyUsed / profileData.loginLimits.dailyLimit) * 100}%` }}
                      ></div>
                    </div>
                  </div>
                  <div>
                    <div className="flex justify-between text-xs mb-1 font-medium">
                      <span className="text-gray-500">Weekly Logins</span>
                      <span className="text-gray-700">{profileData.loginLimits.weeklyLimit - profileData.loginLimits.weeklyUsed} remaining</span>
                    </div>
                    <div className="w-full bg-gray-200 h-1.5 rounded-full overflow-hidden">
                      <div 
                        className={`h-full ${profileData.loginLimits.weeklyLimit - profileData.loginLimits.weeklyUsed === 0 ? 'bg-red-500' : 'bg-blue-500'}`} 
                        style={{ width: `${(profileData.loginLimits.weeklyUsed / profileData.loginLimits.weeklyLimit) * 100}%` }}
                      ></div>
                    </div>
                  </div>
                </div>
              </div>
            )}

            <div className="flex gap-3 pt-2">
              <button
                type="button"
                onClick={() => setIsLogoutModalOpen(false)}
                className="flex-1 px-4 py-3 border border-gray-200 rounded-xl text-gray-500 hover:text-gray-700 hover:bg-gray-50 transition-all font-medium text-sm"
              >
                Cancel
              </button>
              <button
                onClick={() => { setIsLogoutModalOpen(false); onLogout(); }}
                className="flex-1 px-4 py-3 bg-red-500 text-white rounded-xl hover:bg-red-600 transition-all font-bold text-sm shadow-sm"
              >
                Yes, Log Out
              </button>
            </div>
          </div>
        </Modal>

        {/* Page Content */}
        <main className="flex-1 overflow-y-auto">
          <Outlet />
        </main>
      </div>
    </div>
  );
}
