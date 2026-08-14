import React, { useState } from 'react';
import { Outlet, NavLink, useLocation } from 'react-router-dom';
import { LayoutDashboard, Video, Users, LogOut, Tag, Bell, BookOpen, Menu, X } from 'lucide-react';

interface AdminLayoutProps {
  onLogout: () => void;
}

export default function AdminLayout({ onLogout }: AdminLayoutProps) {
  const [isMobileMenuOpen, setIsMobileMenuOpen] = useState(false);
  const [isHovered, setIsHovered] = useState(false);
  const isSidebarExpanded = isHovered;
  const location = useLocation();

  const navItems = [
    { path: '/admin/overview', icon: LayoutDashboard, label: 'Overview', desc: 'Dashboard & Analytics' },
    { path: '/admin/courses', icon: BookOpen, label: 'Courses', desc: 'Manage Browse Catalog' },
    { path: '/admin/content', icon: Video, label: 'Content', desc: 'Programs & Videos' },
    { path: '/admin/users', icon: Users, label: 'Users', desc: 'User Management' },
    { path: '/admin/pricing', icon: Tag, label: 'Pricing', desc: 'Plans & Billing' },
  ];

  const userStr = localStorage.getItem('user');
  const user = userStr ? JSON.parse(userStr) : null;
  const initials = (user?.fullName || user?.email || 'A').charAt(0).toUpperCase();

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

  const currentPage = navItems.find(item => location.pathname.startsWith(item.path));

  return (
    <div className="flex h-screen bg-[#F0F2F5] overflow-hidden text-brand-secondary font-sans">
      {/* ============ DESKTOP SIDEBAR ============ */}
      <div className="hidden lg:block relative z-[100] w-[104px] flex-shrink-0">
        <aside 
          onMouseEnter={() => setIsHovered(true)}
          onMouseLeave={() => setIsHovered(false)}
          className={`fixed top-4 left-4 h-[calc(100vh-2rem)] rounded-3xl flex flex-col bg-[#0B1120] border border-white/5 shadow-2xl overflow-hidden transition-all duration-300 ease-in-out ${isSidebarExpanded ? 'w-64' : 'w-20'}`}
        >
          {/* Logo */}
          <div className={`h-24 flex items-center pt-2 transition-all duration-300 ${isSidebarExpanded ? 'px-8' : 'justify-center'}`}>
            <div className="flex items-center h-8 w-full justify-center">
              <img src="/Marketable.png" alt="Marketable Logo" className={`h-full w-auto object-contain transition-all duration-500 opacity-90 ${!isSidebarExpanded && 'scale-75'}`} />
            </div>
          </div>
          
          {/* Nav Items */}
          <nav className={`flex-1 flex flex-col gap-2 mt-4 ${isSidebarExpanded ? 'px-4' : 'items-center px-0'}`}>
            {navItems.map((item) => {
              const isActive = location.pathname.startsWith(item.path);
              return (
                <NavLink
                  key={item.path}
                  to={item.path}
                  className={`flex items-center rounded-xl transition-all duration-300 relative overflow-hidden group ${
                    isActive 
                      ? 'bg-white/5 text-white' 
                      : 'text-gray-400 hover:text-white hover:bg-white/5'
                  } ${isSidebarExpanded ? 'px-4 py-3.5 gap-4 w-full' : 'w-12 h-12 justify-center'}`}
                  title={!isSidebarExpanded ? item.label : undefined}
                >
                  {/* Active Indicator Line */}
                  <div className={`absolute left-0 top-1/2 -translate-y-1/2 w-1.5 h-8 bg-blue-500 rounded-r-full transition-all duration-300 ${isActive ? 'opacity-100' : 'opacity-0 -translate-x-full'}`}></div>
                  
                  <div className={`flex items-center justify-center flex-shrink-0 transition-transform duration-300 ${isActive && isSidebarExpanded && 'translate-x-1'} ${isSidebarExpanded ? 'w-5 h-5' : 'w-5 h-5'}`}>
                    <item.icon className={isSidebarExpanded ? 'w-5 h-5' : 'w-5 h-5'} strokeWidth={isActive ? 2.5 : 2} />
                  </div>
                  <div className={`flex-1 min-w-0 transition-all duration-300 whitespace-nowrap flex flex-col ${isSidebarExpanded ? 'opacity-100 translate-x-1' : 'opacity-0 hidden'}`}>
                    <span className={`text-[14px] font-bold block ${isActive ? 'text-white' : 'text-gray-300 group-hover:text-white'}`}>{item.label}</span>
                  </div>
                </NavLink>
              );
            })}
          </nav>

          {/* User Card + Logout */}
          <div className={`pb-6 relative z-10 transition-all duration-500 ${isSidebarExpanded ? 'px-4' : 'flex flex-col items-center'}`}>
            <div className={`bg-white/5 border border-white/10 rounded-2xl mb-3 transition-all duration-500 overflow-hidden flex items-center justify-center ${isSidebarExpanded ? 'p-3' : 'w-12 h-12 p-0 rounded-full'}`}>
              <div className={`flex items-center gap-3 w-full ${!isSidebarExpanded && 'justify-center'}`}>
                <div className="w-10 h-10 rounded-full bg-blue-600 flex items-center justify-center shadow-lg shadow-blue-600/20 flex-shrink-0">
                  <span className="text-white font-bold text-sm tracking-wider">{initials}</span>
                </div>
                <div className={`overflow-hidden flex-1 transition-all duration-500 whitespace-nowrap ${isSidebarExpanded ? 'w-auto opacity-100' : 'w-0 opacity-0 hidden'}`}>
                  <p className="text-sm font-bold text-white truncate">{user?.fullName || user?.email || 'Admin'}</p>
                  <p className="text-[10px] text-blue-400 font-bold uppercase tracking-wider mt-0.5">{user?.role || 'ADMIN'}</p>
                </div>
              </div>
            </div>
            
            <button
              onClick={onLogout}
              title={!isSidebarExpanded ? "Sign Out" : undefined}
              className={`flex items-center justify-center gap-3 rounded-xl text-red-400 hover:text-white hover:bg-red-500 transition-all duration-300 font-bold text-sm ${
                isSidebarExpanded ? 'w-full px-4 py-3' : 'w-12 h-12 bg-white/5 rounded-xl'
              }`}
            >
              <LogOut className="w-5 h-5" strokeWidth={2.5} />
              {isSidebarExpanded && <span className="transition-all duration-300">Sign Out</span>}
            </button>
          </div>
        </aside>
      </div>

      {/* ============ MOBILE HEADER ============ */}
      <div className="lg:hidden fixed top-0 left-0 right-0 h-16 bg-white border-b border-gray-100 flex items-center justify-between px-4 z-50">
        <div className="flex items-center gap-3">
          <div className="h-8">
             <img src="/Marketable.png" alt="Marketable Logo" className="h-full w-auto object-contain" />
          </div>
          <div>
            <p className="text-[10px] text-gray-400 font-medium">{currentPage?.label || 'Admin'}</p>
          </div>
        </div>
        <div className="flex items-center gap-2">
          <button 
            onClick={() => setIsMobileMenuOpen(!isMobileMenuOpen)}
            className="w-10 h-10 flex items-center justify-center rounded-xl bg-gray-100 text-gray-600 transition-all"
          >
            {isMobileMenuOpen ? <X size={20} /> : <Menu size={20} />}
          </button>
        </div>
      </div>

      {/* ============ MOBILE MENU OVERLAY ============ */}
      {isMobileMenuOpen && (
        <div className="lg:hidden fixed inset-0 top-16 bg-white z-40 flex flex-col justify-between pb-8 overflow-y-auto">
          <nav className="p-4 space-y-2 mt-2">
            {navItems.map((item) => {
              const isActive = location.pathname.startsWith(item.path);
              return (
                <NavLink
                  key={item.path}
                  to={item.path}
                  onClick={() => setIsMobileMenuOpen(false)}
                  className={`group flex items-center gap-3 px-4 py-4 rounded-xl transition-all duration-300 ${
                    isActive 
                      ? 'bg-[#2563EB] text-white shadow-md' 
                      : 'text-gray-500 hover:bg-gray-50'
                  }`}
                >
                  <item.icon className={`w-5 h-5 ${isActive ? 'text-white' : ''}`} />
                  <span className="text-sm font-semibold">{item.label}</span>
                </NavLink>
              );
            })}
          </nav>
          
          <div className="p-4">
             <button
              onClick={() => { setIsMobileMenuOpen(false); onLogout(); }}
              className="flex items-center justify-center gap-2 w-full px-4 py-3.5 rounded-xl text-red-500 bg-red-50 transition-all font-semibold text-sm"
             >
              <LogOut className="w-5 h-5" />
              Sign Out
             </button>
          </div>
        </div>
      )}

      {/* ============ MAIN CONTENT ============ */}
      <main className="flex-1 flex flex-col relative overflow-hidden lg:pt-0 pt-16">
        {/* Desktop Top Header */}
        <header className="hidden lg:flex h-20 items-center justify-between px-8 bg-white border-b border-gray-100 z-10 flex-shrink-0">
          <div>
            <h2 className="text-xl font-extrabold text-[#111111] leading-tight">{currentPage?.label || 'Dashboard'}</h2>
            <p className="text-[13px] text-gray-400 font-medium">{currentPage?.desc || ''}</p>
          </div>
          <div className="flex items-center gap-4">
            <button className="w-10 h-10 rounded-xl bg-gray-50 flex items-center justify-center text-gray-500 hover:bg-gray-100 transition-all relative">
              <Bell className="w-5 h-5" />
              <span className="absolute top-2.5 right-2.5 w-2 h-2 bg-red-500 rounded-full border border-white"></span>
            </button>
            <div className="w-10 h-10 rounded-full bg-[#2563EB] flex items-center justify-center shadow-md cursor-pointer hover:shadow-lg transition-shadow">
              <span className="text-white font-bold text-sm">{initials}</span>
            </div>
          </div>
        </header>

        {/* Page Content */}
        <div className="flex-1 overflow-auto bg-[#F0F2F5] relative z-10">
          <Outlet />
        </div>
      </main>
    </div>
  );
}
