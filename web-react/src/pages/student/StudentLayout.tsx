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
  Check
} from 'lucide-react';

interface StudentLayoutProps {
  onLogout: () => void;
}

export default function StudentLayout({ onLogout }: StudentLayoutProps) {
  const location = useLocation();
  const [isMobileMenuOpen, setIsMobileMenuOpen] = useState(false);
  const [notifications, setNotifications] = useState<any[]>([]);
  const [isNotificationOpen, setIsNotificationOpen] = useState(false);
  const notificationRef = useRef<HTMLDivElement>(null);

  useEffect(() => {
    const fetchNotifications = async () => {
      try {
        const data = await studentApi.getNotifications();
        setNotifications(data);
      } catch (error) {
        console.error('Failed to fetch notifications', error);
      }
    };
    fetchNotifications();

    const handleClickOutside = (event: MouseEvent) => {
      if (notificationRef.current && !notificationRef.current.contains(event.target as Node)) {
        setIsNotificationOpen(false);
      }
    };
    document.addEventListener('mousedown', handleClickOutside);
    return () => document.removeEventListener('mousedown', handleClickOutside);
  }, []);

  const unreadCount = notifications.filter(n => !n.isRead).length;

  const handleMarkRead = async (id: string) => {
    try {
      await studentApi.markNotificationRead(id);
      setNotifications(notifications.map(n => n.id === id ? { ...n, isRead: true } : n));
    } catch (error) {
      console.error('Failed to mark read', error);
    }
  };

  const handleMarkAllRead = async () => {
    try {
      await studentApi.markAllNotificationsRead();
      setNotifications(notifications.map(n => ({ ...n, isRead: true })));
    } catch (error) {
      console.error('Failed to mark all read', error);
    }
  };

  const navItems = [
    { icon: Home, label: 'Home', path: '/student/home' },
    { icon: Box, label: 'Courses', path: '/student/courses' },
    { icon: LayoutDashboard, label: 'Dashboard', path: '/student/dashboard' },
  ];

  const userStr = localStorage.getItem('user');
  const user = userStr ? JSON.parse(userStr) : null;
  const fullName = user?.fullName || user?.email || 'Adithyan V D';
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

  return (
    <div className="flex h-screen bg-[#F8FAFC] font-sans overflow-hidden">
      {/* Mobile Sidebar Overlay */}
      {isMobileMenuOpen && (
        <div 
          className="fixed inset-0 bg-[#0B1628]/40 backdrop-blur-sm z-40 md:hidden"
          onClick={() => setIsMobileMenuOpen(false)}
        />
      )}

      {/* Sidebar */}
      <aside className={`fixed md:relative w-64 h-full bg-white border-r border-gray-100 flex flex-col flex-shrink-0 z-50 transition-transform duration-300 ${isMobileMenuOpen ? 'translate-x-0' : '-translate-x-full md:translate-x-0'}`}>
        <div className="h-20 flex items-center px-6 border-b border-gray-100">
          <div className="flex items-center h-10 w-full cursor-pointer" onClick={() => window.location.href='/student/dashboard'}>
            <img src="/Marketable.png" alt="Marketable Logo" className="h-full w-auto object-contain" />
          </div>
          <button 
            className="md:hidden ml-auto text-gray-500 hover:text-gray-700"
            onClick={() => setIsMobileMenuOpen(false)}
          >
            <X size={24} />
          </button>
        </div>

        {/* Navigation */}
        <nav className="flex-1 px-4 py-4 space-y-1 overflow-y-auto custom-scrollbar">
          {navItems.map((item) => {
            // Because /student/courses is the main implemented path, we map to it if active
            const isActive = location.pathname.startsWith(item.path) || (item.label === 'Courses' && location.pathname.startsWith('/student/program'));
            
            return (
              <NavLink
                key={item.path}
                to={item.path}
                onClick={() => setIsMobileMenuOpen(false)}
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
            onClick={onLogout}
            className="flex items-center gap-3 px-4 py-3 mt-2 rounded-lg font-medium text-gray-600 hover:bg-red-50 hover:text-red-600 w-full transition-all group"
          >
            <LogOut size={20} strokeWidth={2} className="text-gray-400 group-hover:text-red-500" />
            <span className="text-[14px]">Logout</span>
          </button>
        </nav>

        {/* Promo Box */}
        <div className="p-4 border-t border-gray-100 mt-auto">
          <div className="bg-gradient-to-br from-blue-50 to-blue-100/50 rounded-xl p-4 text-center border border-blue-100">
            <div className="w-8 h-8 bg-white rounded-full flex items-center justify-center mx-auto mb-2 shadow-sm">
              <Crown className="text-yellow-500" size={16} />
            </div>
            <h4 className="font-bold text-gray-900 mb-1 text-sm">Marketable Pro</h4>
            <p className="text-[11px] text-gray-600 mb-3 leading-relaxed">
              Unlock all programs & certificates.
            </p>
            <button className="w-full py-2 bg-blue-600 text-white rounded-lg text-xs font-bold hover:bg-blue-700 transition-colors">
              Upgrade
            </button>
          </div>
        </div>
      </aside>

      {/* Main Content Area */}
      <div className="flex-1 flex flex-col min-w-0 overflow-hidden">
        {/* Top Header */}
        <header className="h-20 bg-white border-b border-gray-100 flex items-center justify-between px-4 sm:px-8 flex-shrink-0 z-10">
          <div className="flex items-center gap-4 w-full md:w-auto">
            <button 
              className="md:hidden text-gray-500 hover:text-gray-700 p-2 -ml-2"
              onClick={() => setIsMobileMenuOpen(true)}
            >
              <Menu size={24} />
            </button>
            <div className="relative w-full md:w-96">
              <Search className="absolute left-3 top-1/2 -translate-y-1/2 text-gray-400" size={18} />
            <input 
              type="text" 
              placeholder="Search for courses, modules, videos..." 
              className="w-full pl-10 pr-16 py-2.5 bg-gray-50 border border-gray-100 rounded-xl text-sm focus:outline-none focus:bg-white focus:border-blue-200 transition-all text-gray-700"
            />
            <div className="absolute right-3 top-1/2 -translate-y-1/2 flex items-center gap-1 text-[10px] text-gray-400 font-medium">
              <span className="px-1.5 py-0.5 border border-gray-200 rounded">Ctrl</span>
              <span>/</span>
            </div>
          </div>
          </div>

          <div className="flex items-center gap-6">
            <div className="relative" ref={notificationRef}>
              <button 
                className="relative text-gray-400 hover:text-gray-600 transition-colors"
                onClick={() => setIsNotificationOpen(!isNotificationOpen)}
              >
                <Bell size={22} />
                {unreadCount > 0 && (
                  <span className="absolute -top-1 -right-1 w-4 h-4 bg-red-500 rounded-full text-white text-[10px] font-bold flex items-center justify-center border-2 border-white">
                    {unreadCount > 9 ? '9+' : unreadCount}
                  </span>
                )}
              </button>

              {isNotificationOpen && (
                <div className="absolute right-0 mt-3 w-80 bg-white rounded-2xl shadow-xl border border-gray-100 z-50 overflow-hidden flex flex-col max-h-[400px]">
                  <div className="p-4 border-b border-gray-100 flex items-center justify-between bg-gray-50/50">
                    <h3 className="font-bold text-gray-900">Notifications</h3>
                    {unreadCount > 0 && (
                      <button 
                        onClick={handleMarkAllRead}
                        className="text-xs font-semibold text-blue-600 hover:text-blue-800 transition-colors flex items-center gap-1"
                      >
                        <Check size={14} /> Mark all read
                      </button>
                    )}
                  </div>
                  <div className="flex-1 overflow-y-auto custom-scrollbar">
                    {notifications.length === 0 ? (
                      <div className="p-8 text-center text-gray-500 text-sm">
                        No notifications yet.
                      </div>
                    ) : (
                      <div className="divide-y divide-gray-50">
                        {notifications.map(n => (
                          <div 
                            key={n.id} 
                            onClick={() => !n.isRead && handleMarkRead(n.id)}
                            className={`p-4 transition-colors cursor-pointer ${n.isRead ? 'bg-white opacity-70' : 'bg-blue-50/30 hover:bg-blue-50/50'}`}
                          >
                            <div className="flex items-start justify-between gap-2 mb-1">
                              <h4 className={`text-sm font-semibold ${n.isRead ? 'text-gray-700' : 'text-gray-900'}`}>
                                {n.title}
                              </h4>
                              {!n.isRead && <div className="w-2 h-2 rounded-full bg-blue-600 flex-shrink-0 mt-1.5" />}
                            </div>
                            <p className="text-xs text-gray-500 leading-relaxed mb-2">
                              {n.message}
                            </p>
                            <span className="text-[10px] font-medium text-gray-400">
                              {new Date(n.createdAt).toLocaleDateString()}
                            </span>
                          </div>
                        ))}
                      </div>
                    )}
                  </div>
                </div>
              )}
            </div>

            <div className="flex items-center gap-3 border-l border-gray-100 pl-6 cursor-pointer">
              <img 
                src={`https://ui-avatars.com/api/?name=${encodeURIComponent(fullName)}&background=0D8ABC&color=fff`} 
                alt="Profile" 
                className="w-10 h-10 rounded-full shadow-sm"
              />
              <div className="hidden sm:block">
                <p className="text-sm font-bold text-[#111111]">{fullName}</p>
                <p className="text-[11px] text-gray-500 font-medium">{role}</p>
              </div>
            </div>
          </div>
        </header>

        {/* Page Content */}
        <main className="flex-1 overflow-y-auto">
          <Outlet />
        </main>
      </div>
    </div>
  );
}
