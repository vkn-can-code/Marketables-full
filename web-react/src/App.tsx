import React, { useState } from 'react';
import { BrowserRouter as Router, Routes, Route, Navigate } from 'react-router-dom';
import PublicLayout from './layouts/PublicLayout';
import AdminLayout from './layouts/AdminLayout';
import Overview from './pages/admin/Overview';
import CourseManagement from './pages/admin/CourseManagement';
import ContentManagement from './pages/admin/ContentManagement';
import UserManagement from './pages/admin/UserManagement';
import PriceManagement from './pages/admin/PriceManagement';


import Landing from './pages/Landing';
import Catalog from './pages/Catalog';
import ProgramDetails from './pages/ProgramDetails';
import Business from './pages/Business';
import Login from './pages/Login';
import Register from './pages/Register';
import CheckoutPage from './pages/CheckoutPage';
import PaymentSuccess from './pages/PaymentSuccess';
import DownloadApp from './pages/DownloadApp';

import StudentLayout from './pages/student/StudentLayout';
import StudentDashboard from './pages/student/Dashboard';
import StudentCourseView from './pages/student/CourseView';
import StudentVideoPlayerView from './pages/student/VideoPlayerView';

function App() {
  const [isAuthenticated, setIsAuthenticated] = useState<boolean>(!!localStorage.getItem('token'));
  const [userRole, setUserRole] = useState<'admin' | 'student' | null>(() => {
    const userStr = localStorage.getItem('user');
    if (userStr) {
      try {
        const user = JSON.parse(userStr);
        const roleStr = user.role?.toLowerCase();
        if (roleStr === 'student') return 'student';
        return 'admin';
      } catch (e) {
        return null;
      }
    }
    return null;
  });

  const handleLogout = () => {
    localStorage.clear(); 
    setIsAuthenticated(false); 
    setUserRole(null);
  };

  const getRedirectPath = () => {
    const redirectUrl = sessionStorage.getItem('redirectUrl');
    if (redirectUrl) {
      sessionStorage.removeItem('redirectUrl');
      return redirectUrl;
    }
    if (userRole === 'student') return '/student'; 
    return '/admin';
  };

  return (
    <Router>
      <div className="min-h-screen bg-gray-50 text-gray-900 selection:bg-brand-blue-light selection:text-brand-primary font-sans">
        <Routes>
          {/* Public Routes with Shared Layout */}
          <Route element={<PublicLayout />}>
            <Route path="/" element={<Landing />} />
            <Route path="/browse" element={<Catalog />} />
            <Route path="/program/:id" element={<ProgramDetails />} />
            <Route path="/business" element={<Business />} />
          </Route>

          {/* Standalone Public Routes */}
          <Route 
            path="/login" 
            element={isAuthenticated ? <Navigate to={getRedirectPath()} replace /> : <Login onLogin={(role) => { setIsAuthenticated(true); setUserRole(role as 'admin' | 'student'); }} />} 
          />
          <Route 
            path="/register" 
            element={isAuthenticated ? <Navigate to={getRedirectPath()} replace /> : <Register onLogin={(role) => { setIsAuthenticated(true); setUserRole(role as 'admin' | 'student'); }} />} 
          />

          <Route 
            path="/admin" 
            element={isAuthenticated && userRole === 'admin' ? <AdminLayout onLogout={handleLogout} /> : <Navigate to="/login" replace />}
          >
            <Route index element={<Navigate to="overview" replace />} />
            <Route path="overview" element={<Overview />} />
            <Route path="courses" element={<CourseManagement />} />
            <Route path="content" element={<ContentManagement />} />
            <Route path="users" element={<UserManagement />} />
            <Route path="pricing" element={<PriceManagement />} />
          </Route>



          {/* Protected Student Routes */}
          <Route 
            path="/student" 
            element={isAuthenticated && userRole === 'student' ? <StudentLayout onLogout={handleLogout} /> : <Navigate to="/login" replace />}
          >
            <Route index element={<Navigate to="dashboard" replace />} />
            <Route path="home" element={<Navigate to="dashboard" replace />} />
            <Route path="dashboard" element={<StudentDashboard />} />
            <Route path="courses" element={<StudentCourseView />} />
            <Route path="program/:id" element={<StudentCourseView />} />
            <Route path="video/:videoId" element={<StudentVideoPlayerView />} />
          </Route>

          {/* Payment Routes (Accessed via Web or Deep Link) */}
          <Route path="/checkout/:programId" element={<CheckoutPage />} />
          <Route path="/payment-success" element={<PaymentSuccess />} />
          <Route path="/download-app" element={<DownloadApp />} />

          {/* Fallback route */}
          <Route path="*" element={<Navigate to="/" replace />} />
        </Routes>
      </div>
    </Router>
  );
}

export default App;
