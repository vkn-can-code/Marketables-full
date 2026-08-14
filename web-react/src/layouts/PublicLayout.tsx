import React from 'react';
import { Outlet, useNavigate, Link } from 'react-router-dom';
import { Search, ChevronDown, TrendingUp, Menu, X } from 'lucide-react';

export default function PublicLayout() {
  const navigate = useNavigate();
  const [isMobileMenuOpen, setIsMobileMenuOpen] = React.useState(false);
  const isLoggedIn = !!localStorage.getItem('token');

  return (
    <div className="min-h-screen flex flex-col bg-white text-brand-secondary font-sans selection:bg-brand-blue-light selection:text-brand-primary">
      {/* Navbar */}
      <nav className="flex items-center justify-between px-6 py-4 bg-white border-b border-brand-border sticky top-0 z-50">
        <div className="flex items-center gap-6 flex-1">
          {/* Logo */}
          <div className="flex items-center cursor-pointer h-10" onClick={() => navigate('/')}>
            <img src="/Marketable.png" alt="Marketable Logo" className="h-full w-auto object-contain" />
          </div>
          
          {/* Explore Dropdown */}
          <button 
            onClick={() => navigate('/browse')}
            className="hidden md:flex items-center gap-2 bg-brand-primary text-white px-4 py-2 rounded font-semibold hover:bg-blue-700 transition-colors"
          >
            Explore
            <ChevronDown size={16} />
          </button>

          {/* Search Bar */}
          <div className="hidden lg:flex flex-1 max-w-md relative">
            <input 
              type="text" 
              placeholder="What do you want to learn?" 
              className="w-full pl-4 pr-10 py-3 rounded-full bg-white border border-brand-border text-brand-secondary placeholder-gray-500 focus:outline-none focus:border-brand-primary focus:ring-1 focus:ring-brand-primary text-sm shadow-sm"
            />
            <div className="absolute right-1 top-1 w-10 h-10 bg-brand-primary rounded-full flex items-center justify-center cursor-pointer hover:bg-blue-700 transition-colors">
              <Search className="text-white" size={18} />
            </div>
          </div>
        </div>

        <div className="hidden md:flex gap-4 items-center">
          <Link to="/business" className="text-brand-secondary hover:text-brand-primary font-medium transition-colors text-sm">
            Marketable for Business
          </Link>
          {isLoggedIn ? (
            <button 
              onClick={() => navigate('/student/dashboard')}
              className="px-5 py-3 rounded bg-brand-primary text-white font-bold hover:bg-blue-700 transition-colors text-sm shadow-sm"
            >
              Dashboard
            </button>
          ) : (
            <>
              <button 
                onClick={() => navigate('/login')}
                className="px-4 py-2 text-brand-secondary font-semibold hover:text-brand-primary transition-colors text-sm"
              >
                Login
              </button>
              <button 
                onClick={() => navigate('/register')}
                className="px-5 py-3 rounded bg-brand-primary text-white font-bold hover:bg-blue-700 transition-colors text-sm shadow-sm"
              >
                Join for Free
              </button>
            </>
          )}
        </div>

        {/* Mobile Menu Button */}
        <div className="md:hidden flex items-center">
          <button 
            onClick={() => setIsMobileMenuOpen(!isMobileMenuOpen)}
            className="text-brand-secondary p-2"
          >
            {isMobileMenuOpen ? <X size={24} /> : <Menu size={24} />}
          </button>
        </div>
      </nav>

      {/* Mobile Menu Overlay */}
      {isMobileMenuOpen && (
        <div className="md:hidden fixed inset-0 bg-white z-[100] flex flex-col h-screen animate-fade-in">
          {/* Header */}
          <div className="flex items-center justify-between px-6 py-4 border-b border-gray-100">
            <div className="flex items-center cursor-pointer h-8" onClick={() => { setIsMobileMenuOpen(false); navigate('/'); }}>
              <img src="/Marketable.png" alt="Marketable Logo" className="h-full w-auto object-contain" />
            </div>
            <button onClick={() => setIsMobileMenuOpen(false)} className="text-[#111111] p-1">
              <X size={24} />
            </button>
          </div>

          {/* Links */}
          <div className="flex flex-col px-6 py-2 overflow-y-auto">
            <Link 
              to="/browse" 
              onClick={() => setIsMobileMenuOpen(false)}
              className="text-[#111111] font-medium py-4 border-b border-gray-100 text-[15px]"
            >
              Explore Programs
            </Link>
            <Link 
              to="/business" 
              onClick={() => setIsMobileMenuOpen(false)}
              className="text-[#111111] font-medium py-4 border-b border-gray-100 text-[15px]"
            >
              Marketable for Business
            </Link>
            {isLoggedIn ? (
              <button 
                onClick={() => { setIsMobileMenuOpen(false); navigate('/student/dashboard'); }}
                className="w-full mt-6 px-4 py-3.5 rounded bg-[#0B57D0] text-white font-bold hover:bg-[#0842a0] transition-colors shadow-sm text-center"
              >
                Dashboard
              </button>
            ) : (
              <>
                <button 
                  onClick={() => { setIsMobileMenuOpen(false); navigate('/login'); }}
                  className="text-left text-[#111111] font-medium py-4 border-b border-gray-100 text-[15px]"
                >
                  Login
                </button>
                <button 
                  onClick={() => { setIsMobileMenuOpen(false); navigate('/register'); }}
                  className="w-full mt-6 px-4 py-3.5 rounded bg-[#0B57D0] text-white font-bold hover:bg-[#0842a0] transition-colors shadow-sm text-center"
                >
                  Join for Free
                </button>
              </>
            )}
          </div>
        </div>
      )}

      {/* Main Content Area */}
      <main className="flex-1 flex flex-col">
        <Outlet />
      </main>

      {/* Footer */}
      <footer className="bg-brand-light pt-16 pb-8 px-6 lg:px-24 border-t border-brand-border">
        <div className="grid grid-cols-2 md:grid-cols-4 gap-8 mb-12">
          <div>
            <div className="h-10 mb-4">
              <img src="/Marketable.png" alt="Marketable Logo" className="h-full w-auto object-contain" />
            </div>
            <ul className="space-y-2 text-sm text-gray-600">
              <li><Link to="/about" className="hover:text-brand-primary transition-colors">About</Link></li>
              <li><Link to="/browse" className="hover:text-brand-primary transition-colors">What We Offer</Link></li>
              <li><Link to="#" className="hover:text-brand-primary transition-colors">Leadership</Link></li>
              <li><Link to="#" className="hover:text-brand-primary transition-colors">Careers</Link></li>
            </ul>
          </div>
          <div>
            <h4 className="font-bold mb-4 text-brand-secondary">Community</h4>
            <ul className="space-y-2 text-sm text-gray-600">
              <li><Link to="#" className="hover:text-brand-primary transition-colors">Learners</Link></li>
              <li><Link to="#" className="hover:text-brand-primary transition-colors">Partners</Link></li>
              <li><Link to="#" className="hover:text-brand-primary transition-colors">Beta Testers</Link></li>
              <li><Link to="#" className="hover:text-brand-primary transition-colors">Blog</Link></li>
            </ul>
          </div>
          <div>
            <h4 className="font-bold mb-4 text-brand-secondary">More</h4>
            <ul className="space-y-2 text-sm text-gray-600">
              <li><Link to="#" className="hover:text-brand-primary transition-colors">Press</Link></li>
              <li><Link to="#" className="hover:text-brand-primary transition-colors">Investors</Link></li>
              <li><Link to="#" className="hover:text-brand-primary transition-colors">Terms</Link></li>
              <li><Link to="#" className="hover:text-brand-primary transition-colors">Privacy</Link></li>
            </ul>
          </div>
          <div>
            <div className="flex items-center h-8 mb-4">
              <img src="/Marketable.png" alt="Marketable Logo" className="h-full w-auto object-contain" />
            </div>
            <p className="text-sm text-gray-600">Learn without limits.</p>
          </div>
        </div>
        <div className="flex flex-col md:flex-row justify-between items-center pt-8 border-t border-brand-border text-sm text-gray-500">
          <p>&copy; 2026 Marketable Inc. All rights reserved.</p>
          <div className="flex gap-4 mt-4 md:mt-0">
             <a href="#" className="hover:text-brand-primary transition-colors">Facebook</a>
             <a href="#" className="hover:text-brand-primary transition-colors">Twitter</a>
             <a href="#" className="hover:text-brand-primary transition-colors">LinkedIn</a>
          </div>
        </div>
      </footer>
    </div>
  );
}
