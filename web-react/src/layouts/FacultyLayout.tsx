import React from 'react';
import { Outlet, NavLink } from 'react-router-dom';
import { LayoutDashboard, Library, UploadCloud, HelpCircle, LogOut } from 'lucide-react';

interface FacultyLayoutProps {
  onLogout: () => void;
}

export default function FacultyLayout({ onLogout }: FacultyLayoutProps) {
  const navItems = [
    { path: '/faculty/dashboard', icon: LayoutDashboard, label: 'Dashboard' },
    { path: '/faculty/courses', icon: Library, label: 'My Courses' },
    { path: '/faculty/upload', icon: UploadCloud, label: 'Upload Video' },
    { path: '/faculty/quizzes', icon: HelpCircle, label: 'Quizzes' },
  ];

  return (
    <div className="flex h-screen bg-[#0a0a0a]">
      {/* Sidebar */}
      <aside className="w-64 bg-[#111111] border-r border-white/5 flex flex-col">
        <div className="p-6">
          <h1 className="text-xl font-bold text-white tracking-wider flex items-center gap-2">
            <span className="w-8 h-8 rounded-lg bg-[#5eead4] flex items-center justify-center text-[#111111] font-black">F</span>
            Faculty Portal
          </h1>
        </div>
        
        <nav className="flex-1 px-4 space-y-2 mt-4">
          {navItems.map((item) => (
            <NavLink
              key={item.path}
              to={item.path}
              className={({ isActive }) =>
                `flex items-center gap-3 px-4 py-3 rounded-xl transition-all font-medium ${
                  isActive 
                    ? 'bg-[#5eead4] text-[#111111]' 
                    : 'text-gray-400 hover:text-white hover:bg-white/5'
                }`
              }
            >
              <item.icon className="w-5 h-5" />
              {item.label}
            </NavLink>
          ))}
        </nav>

        <div className="p-4 border-t border-white/5">
          <button
            onClick={onLogout}
            className="flex items-center gap-3 px-4 py-3 w-full text-left rounded-xl text-red-400 hover:bg-red-500/10 transition-all font-medium"
          >
            <LogOut className="w-5 h-5" />
            Sign Out
          </button>
        </div>
      </aside>

      {/* Main Content Area */}
      <main className="flex-1 flex flex-col overflow-hidden relative">
        {/* Aesthetic background glow - Teal for Faculty */}
        <div className="absolute top-0 right-0 w-[500px] h-[500px] bg-teal-500/5 rounded-full blur-[120px] pointer-events-none"></div>

        {/* Top Header */}
        <header className="h-20 flex items-center justify-between px-8 border-b border-white/5 bg-[#111111]/50 backdrop-blur-md z-10">
          <h2 className="text-xl font-semibold text-white">Faculty Workspace</h2>
          <div className="flex items-center gap-4">
            <div className="w-10 h-10 rounded-full bg-white/10 flex items-center justify-center border border-white/20">
              <span className="text-[#5eead4] font-bold">FA</span>
            </div>
          </div>
        </header>

        {/* Page Content */}
        <div className="flex-1 overflow-auto p-8 relative z-10">
          <Outlet />
        </div>
      </main>
    </div>
  );
}
