import axios from 'axios';

const API_URL = import.meta.env.VITE_API_URL || '/api';

const api = axios.create({
  baseURL: API_URL,
  headers: {
    'Content-Type': 'application/json',
  },
});

api.interceptors.request.use((config) => {
  const token = localStorage.getItem('token');
  if (token) {
    config.headers.Authorization = `Bearer ${token}`;
  }
  return config;
});

api.interceptors.response.use(
  (response) => response,
  (error) => {
    if (error.response && (error.response.status === 401 || error.response.status === 403)) {
      if (
        error.response.data?.logoutRequired || 
        error.response.data?.error === 'Session expired or logged in from another device' ||
        error.response.data?.error === 'Invalid or expired token' ||
        error.response.data?.error === 'Authorization header missing or malformed'
      ) {
        localStorage.removeItem('token');
        localStorage.removeItem('user');
        window.location.href = '/login?expired=true';
      }
    }
    return Promise.reject(error);
  }
);

export const adminApi = {
  getOverview: () => api.get('/admin/overview').then(res => res.data),
  
  getContent: () => api.get('/admin/content?t=' + new Date().getTime()).then(res => res.data),
  createProgram: (data: any) => api.post('/admin/programs', data).then(res => res.data),
  editProgram: (id: string, data: any) => api.put(`/admin/programs/${id}`, data).then(res => res.data),
  createModule: (data: any) => api.post('/admin/modules', data).then(res => res.data),
  editModule: (id: string, title: string) => api.put(`/admin/modules/${id}`, { title }).then(res => res.data),
  toggleModulePublish: (id: string, isPublished: boolean) => api.put(`/admin/modules/${id}/publish`, { isPublished }).then(res => res.data),
  createVideo: (data: any) => api.post('/admin/videos', data).then(res => res.data),
  getCloudflareUploadUrl: (title?: string) => api.post('/admin/videos/upload-url', { title }).then(res => res.data),
  editVideo: (id: string, title: string) => api.put(`/admin/videos/${id}`, { title }).then(res => res.data),
  toggleVideoPublish: (id: string, isPublished: boolean) => api.put(`/admin/videos/${id}/publish`, { isPublished }).then(res => res.data),
  reorderVideos: (moduleId: string, videos: any[]) => api.put(`/admin/modules/${moduleId}/reorder-videos`, { videos }).then(res => res.data),
  deleteProgram: (id: string) => api.delete(`/admin/programs/${id}`).then(res => res.data),
  deleteModule: (id: string) => api.delete(`/admin/modules/${id}`).then(res => res.data),
  deleteVideo: (id: string) => api.delete(`/admin/videos/${id}`).then(res => res.data),
  getHiddenVideos: () => api.get('/admin/hidden-videos').then(res => res.data),
  extendVideoValidity: (id: string, days?: number) => api.post(`/admin/videos/${id}/extend`, { days }).then(res => res.data),
  
  getUsers: (params?: { page?: number; limit?: number; search?: string; role?: string }) => 
    api.get('/admin/users', { params }).then(res => res.data),
  getUserById: (id: string) => api.get(`/admin/users/${id}`).then(res => res.data),
  createAdmin: (data: any) => api.post('/admin/users/admin', data).then(res => res.data),
  createFaculty: (data: any) => api.post('/admin/users/faculty', data).then(res => res.data),
  createStudent: (data: any) => api.post('/admin/users/student', data).then(res => res.data),
  updateUser: (id: string, data: any) => api.put(`/admin/users/${id}`, data).then(res => res.data),
  deleteUser: (id: string) => api.delete(`/admin/users/${id}`).then(res => res.data),
  revokeDevice: (userId: string) => api.post(`/admin/users/${userId}/revoke-device`).then(res => res.data),
  resetFace: (userId: string) => api.post(`/admin/users/${userId}/reset-face`).then(res => res.data),
  resetLoginLimits: (userId: string) => api.post(`/admin/users/${userId}/reset-logins`).then(res => res.data),
  reactivateSubscription: (userId: string, data: { subscriptionId: string, reactivationDays: number, notes?: string }) => api.post(`/admin/users/${userId}/reactivate-subscription`, data).then(res => res.data),
  
  getQuizzes: () => api.get('/admin/quizzes').then(res => res.data),
  createQuiz: (data: any) => api.post('/admin/quizzes', data).then(res => res.data),
  updateQuiz: (id: string, data: any) => api.put(`/admin/quizzes/${id}`, data).then(res => res.data),
  deleteQuiz: (id: string) => api.delete(`/admin/quizzes/${id}`).then(res => res.data),

  getPricing: () => api.get('/admin/pricing').then(res => res.data),
  updatePricing: (data: any) => api.put('/admin/pricing', data).then(res => res.data),

  getCourses: () => api.get('/admin/courses').then(res => res.data),
  createCourse: (data: any) => api.post('/admin/courses', data).then(res => res.data),
  updateCourse: (id: string, data: any) => api.put(`/admin/courses/${id}`, data).then(res => res.data),
  deleteCourse: (id: string) => api.delete(`/admin/courses/${id}`).then(res => res.data),
};

export const publicApi = {
  getPricing: () => api.get('/pricing').then(res => res.data),
  getCourses: () => api.get('/courses').then(res => res.data),
  getProgramDetails: (id: string) => api.get(`/programs/${id}`).then(res => res.data),
};

export const studentApi = {
  getProfile: () => api.get('/user/profile').then(res => res.data),
  getPrograms: () => api.get('/program').then(res => res.data),
  getDashboard: () => api.get('/user/analytics').then(res => res.data),
  getProgramTimeline: (programId: string) => api.get(`/program/${programId}/timeline`).then(res => res.data),
  getStreamToken: (videoId: string) => api.get(`/video/${videoId}/stream-token`).then(res => res.data),
  getQuiz: (videoId: string) => api.get(`/quiz/video/${videoId}`).then(res => res.data),
  submitQuiz: (quizId: string, score: number) => api.post(`/quiz/${quizId}/attempt`, { score }).then(res => res.data),
  createOrder: (programId: string) => api.post(`/payment/create-order`, { programId }).then(res => res.data),
  getNotifications: () => api.get(`/user/notifications`).then(res => res.data),
  markNotificationRead: (id: string) => api.put(`/user/notifications/${id}/read`).then(res => res.data),
  markAllNotificationsRead: () => api.put(`/user/notifications/all/read`).then(res => res.data),
  markVideoCompleted: (videoId: string, isCompleted: boolean = true) => api.post(`/video/${videoId}/progress`, { isCompleted }).then(res => res.data),
};

export default api;

