import React, { useState } from 'react';
import { BrowserRouter as Router, Routes, Route, Navigate } from 'react-router-dom';
import AdminLayout from './layouts/AdminLayout';
import Overview from './pages/admin/Overview';
import ContentManagement from './pages/admin/ContentManagement';
import UserManagement from './pages/admin/UserManagement';
import QuizManagement from './pages/admin/QuizManagement';

import FacultyLayout from './layouts/FacultyLayout';
import FacultyDashboard from './pages/faculty/Dashboard';
import FacultyCourses from './pages/faculty/FacultyCourses';
import VideoUpload from './pages/faculty/VideoUpload';
import FacultyQuizzes from './pages/faculty/FacultyQuizzes';

import Login from './pages/Login';
import CheckoutPage from './pages/CheckoutPage';
import PaymentSuccess from './pages/PaymentSuccess';

function App() {
  // Read initial auth state from localStorage to persist across refreshes
  const [isAuthenticated, setIsAuthenticated] = useState<boolean>(!!localStorage.getItem('token'));
  const [userRole, setUserRole] = useState<'admin' | 'faculty' | null>(() => {
    const userStr = localStorage.getItem('user');
    if (userStr) {
      try {
        const user = JSON.parse(userStr);
        return user.role?.toLowerCase() === 'faculty' ? 'faculty' : 'admin';
      } catch (e) {
        return null;
      }
    }
    return null;
  });

  return (
    <Router>
      <div className="min-h-screen bg-[#111111] text-white selection:bg-[#E2F835]/30 font-sans">
        <Routes>
          {/* Public Login Route */}
          <Route 
            path="/login" 
            element={isAuthenticated ? <Navigate to={userRole === 'faculty' ? "/faculty" : "/admin"} replace /> : <Login onLogin={(role) => { setIsAuthenticated(true); setUserRole(role); }} />} 
          />

          {/* Protected Admin Routes */}
          <Route 
            path="/admin" 
            element={isAuthenticated && userRole === 'admin' ? <AdminLayout onLogout={() => {localStorage.clear(); setIsAuthenticated(false); setUserRole(null);}} /> : <Navigate to="/login" replace />}
          >
            <Route index element={<Navigate to="overview" replace />} />
            <Route path="overview" element={<Overview />} />
            <Route path="content" element={<ContentManagement />} />
            <Route path="users" element={<UserManagement />} />
            <Route path="quizzes" element={<QuizManagement />} />
          </Route>

          {/* Protected Faculty Routes */}
          <Route 
            path="/faculty" 
            element={isAuthenticated && userRole === 'faculty' ? <FacultyLayout onLogout={() => {localStorage.clear(); setIsAuthenticated(false); setUserRole(null);}} /> : <Navigate to="/login" replace />}
          >
            <Route index element={<Navigate to="dashboard" replace />} />
            <Route path="dashboard" element={<FacultyDashboard />} />
            <Route path="courses" element={<FacultyCourses />} />
            <Route path="upload" element={<VideoUpload />} />
            <Route path="quizzes" element={<FacultyQuizzes />} />
          </Route>

          {/* Payment Routes (Accessed via Mobile Deep Link) */}
          <Route path="/checkout/:userId" element={<CheckoutPage />} />
          <Route path="/payment-success" element={<PaymentSuccess />} />

          {/* Redirect root to login */}
          <Route path="/" element={<Navigate to={isAuthenticated ? (userRole === 'faculty' ? "/faculty" : "/admin") : "/login"} replace />} />
          <Route path="*" element={<Navigate to="/login" replace />} />
        </Routes>
      </div>
    </Router>
  );
}

export default App;
