import React, { useState } from 'react';
import { BrowserRouter as Router, Routes, Route, Navigate } from 'react-router-dom';
import AdminLayout from './layouts/AdminLayout';
import Overview from './pages/admin/Overview';
import ContentManagement from './pages/admin/ContentManagement';
import HiddenVideos from './pages/admin/HiddenVideos';
import UserManagement from './pages/admin/UserManagement';
import Login from './pages/Login';
import DownloadApp from './pages/DownloadApp';

import StudentLayout from './pages/student/StudentLayout';
import StudentDashboard from './pages/student/Dashboard';
import StudentCourseView from './pages/student/CourseView';
import StudentCourses from './pages/student/StudentCourses';
import StudentVideoPlayerView from './pages/student/VideoPlayerView';
import StudentProfile from './pages/student/Profile';

function App() {
  const [userRole, setUserRole] = useState<'admin' | 'student' | null>(() => {
    const userStr = localStorage.getItem('user');
    if (userStr && userStr !== 'undefined') {
      try {
        const user = JSON.parse(userStr);
        const roleStr = user?.role?.toLowerCase();
        if (roleStr === 'student') return 'student';
        return 'admin';
      } catch (e) {
        return null;
      }
    }
    return null;
  });

  const [isAuthenticated, setIsAuthenticated] = useState<boolean>(() => {
    const token = localStorage.getItem('token');
    const userStr = localStorage.getItem('user');
    
    // If token exists but user data is missing or corrupted, invalid state
    if (token && (!userStr || userStr === 'undefined')) {
      localStorage.removeItem('token');
      localStorage.removeItem('user');
      return false;
    }
    
    // Also if JSON.parse would fail, we shouldn't be authenticated
    if (token && userStr) {
      try {
        JSON.parse(userStr);
        return true;
      } catch (e) {
        localStorage.removeItem('token');
        localStorage.removeItem('user');
        return false;
      }
    }
    return !!token;
  });

  const handleLogout = async () => {
    try {
      const token = localStorage.getItem('token');
      if (token) {
        await fetch('/api/auth/logout', {
          method: 'POST',
          headers: { 'Authorization': `Bearer ${token}` }
        });
      }
    } catch (e) {
      console.error('Logout API failed', e);
    }

    const deviceId = localStorage.getItem('deviceId');
    localStorage.clear(); 
    if (deviceId) {
      localStorage.setItem('deviceId', deviceId);
    }
    setIsAuthenticated(false); 
    setUserRole(null);
  };

  const getRedirectPath = (role?: string) => {
    const redirectUrl = sessionStorage.getItem('redirectUrl');
    if (redirectUrl && redirectUrl !== '/login' && redirectUrl !== '/') {
      sessionStorage.removeItem('redirectUrl');
      return redirectUrl;
    }
    const effectiveRole = role || userRole;
    if (effectiveRole === 'student') return '/student'; 
    return '/admin';
  };

  return (
    <Router>
      <div className="min-h-screen bg-gray-50 text-gray-900 selection:bg-brand-blue-light selection:text-brand-primary font-sans">
        <Routes>
          {/* Direct Login Page */}
          <Route 
            path="/login" 
            element={isAuthenticated ? <Navigate to={getRedirectPath()} replace /> : <Login onLogin={(role) => { setUserRole(role as 'admin' | 'student'); setIsAuthenticated(true); window.location.replace(getRedirectPath(role)); }} />} 
          />
          <Route 
            path="/" 
            element={<Navigate to="/login" replace />} 
          />
          <Route 
            path="/register" 
            element={<Navigate to="/login" replace />} 
          />

          <Route 
            path="/admin" 
            element={isAuthenticated && userRole === 'admin' ? <AdminLayout onLogout={handleLogout} /> : <Navigate to="/login" replace />}
          >
            <Route index element={<Navigate to="overview" replace />} />
            <Route path="overview" element={<Overview />} />
            <Route path="courses" element={<Navigate to="content" replace />} />
            <Route path="content" element={<ContentManagement />} />
            <Route path="hidden" element={<HiddenVideos />} />
            <Route path="users" element={<UserManagement />} />
          </Route>

          {/* Protected Student Routes */}
          <Route 
            path="/student" 
            element={isAuthenticated && userRole === 'student' ? <StudentLayout onLogout={handleLogout} /> : <Navigate to="/login" replace />}
          >
            <Route index element={<Navigate to="dashboard" replace />} />
            <Route path="home" element={<Navigate to="dashboard" replace />} />
            <Route path="dashboard" element={<StudentDashboard />} />
            <Route path="courses" element={<StudentCourses />} />
            <Route path="program/:id" element={<StudentCourseView />} />
            <Route path="video/:videoId" element={<StudentVideoPlayerView />} />
            <Route path="profile" element={<StudentProfile />} />
          </Route>

          {/* Download App Route */}
          <Route path="/download-app" element={<DownloadApp />} />

          {/* Fallback route */}
          <Route path="*" element={<Navigate to="/login" replace />} />
        </Routes>
      </div>
    </Router>
  );
}

export default App;
