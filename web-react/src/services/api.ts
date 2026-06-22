import axios from 'axios';

const API_URL = import.meta.env.VITE_API_URL || 'http://localhost:3000/api';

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

export const adminApi = {
  getOverview: () => api.get('/admin/overview').then(res => res.data),
  
  getContent: () => api.get('/admin/content?t=' + new Date().getTime()).then(res => res.data),
  createCourse: (data: any) => api.post('/admin/courses', data).then(res => res.data),
  createModule: (data: any) => api.post('/admin/modules', data).then(res => res.data),
  createVideo: (data: any) => api.post('/admin/videos', data).then(res => res.data),
  editVideo: (id: string, title: string) => api.put(`/admin/videos/${id}`, { title }).then(res => res.data),
  reorderVideos: (moduleId: string, videos: any[]) => api.put(`/admin/modules/${moduleId}/reorder-videos`, { videos }).then(res => res.data),
  deleteCourse: (id: string) => api.delete(`/admin/courses/${id}`).then(res => res.data),
  deleteModule: (id: string) => api.delete(`/admin/modules/${id}`).then(res => res.data),
  deleteVideo: (id: string) => api.delete(`/admin/videos/${id}`).then(res => res.data),
  
  getUsers: () => api.get('/admin/users').then(res => res.data),
  createFaculty: (data: any) => api.post('/admin/users/faculty', data).then(res => res.data),
  createStudent: (data: any) => api.post('/admin/users/student', data).then(res => res.data),
  updateUser: (id: string, data: any) => api.put(`/admin/users/${id}`, data).then(res => res.data),
  deleteUser: (id: string) => api.delete(`/admin/users/${id}`).then(res => res.data),
  revokeDevice: (userId: string) => api.post(`/admin/users/${userId}/revoke-device`).then(res => res.data),
  
  getQuizzes: () => api.get('/admin/quizzes').then(res => res.data),
  createQuiz: (data: any) => api.post('/admin/quizzes', data).then(res => res.data),
};

export default api;
