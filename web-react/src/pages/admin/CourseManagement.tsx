import React, { useEffect, useState } from 'react';
import { BookOpen, Edit2, Trash2, Plus, AlertCircle, Layers } from 'lucide-react';
import { adminApi } from '../../services/api';
import Modal from '../../components/Modal';
import { Toast, ThemedAlert } from '../../utils/alert';

export default function CourseManagement() {
  const [courses, setCourses] = useState<any[]>([]);
  const [isModalOpen, setIsModalOpen] = useState(false);
  const [isEditing, setIsEditing] = useState(false);
  const [editId, setEditId] = useState('');
  
  // Form State
  const [title, setTitle] = useState('');
  const [description, setDescription] = useState('');
  const [price, setPrice] = useState(0);
  const [level, setLevel] = useState('Beginner');
  const [topic, setTopic] = useState('General');

  useEffect(() => {
    fetchCourses();
  }, []);

  const fetchCourses = () => {
    adminApi.getCourses()
      .then(data => setCourses(data))
      .catch(err => console.error('Failed to fetch courses', err));
  };

  const handleSaveCourse = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!title.trim()) return;
    try {
      const payload = { title, description, price, level, topic };
      
      if (isEditing) {
        await adminApi.updateCourse(editId, payload);
        Toast.fire({ icon: 'success', title: "Course updated" });
      } else {
        await adminApi.createCourse(payload);
        Toast.fire({ icon: 'success', title: "Course created" });
      }
      setIsModalOpen(false);
      resetForm();
      fetchCourses();
    } catch (e) {
      Toast.fire({ icon: 'error', title: "Error saving course" });
    }
  };

  const resetForm = () => {
    setTitle('');
    setDescription('');
    setPrice(0);
    setLevel('Beginner');
    setTopic('General');
    setIsEditing(false);
    setEditId('');
  };

  const handleDelete = async (id: string) => {
    ThemedAlert.fire({
      title: "Delete Course?",
      text: "Are you sure you want to delete this course?",
      icon: "warning",
      showCancelButton: true,
      confirmButtonText: "Yes, delete",
      cancelButtonText: "Cancel"
    }).then(async (result) => {
      if (result.isConfirmed) {
        try {
          await adminApi.deleteCourse(id);
          Toast.fire({ icon: 'success', title: 'Course deleted successfully' });
          fetchCourses();
        } catch (e) {
          Toast.fire({ icon: 'error', title: 'Failed to delete course' });
        }
      }
    });
  };

  return (
    <div className="max-w-7xl mx-auto space-y-6 animate-fade-in-up">
      {/* Header */}
      <div className="flex flex-col sm:flex-row justify-between sm:items-end gap-4">
        <div>
          <h1 className="text-2xl font-bold text-brand-secondary mb-1">Course Management</h1>
          <p className="text-gray-400 text-sm">Manage public courses displayed on the browse page.</p>
        </div>
        <button 
          onClick={() => { resetForm(); setIsModalOpen(true); }}
          className="hidden md:flex items-center gap-2 px-5 py-3 bg-gradient-to-r from-brand-primary to-blue-500 text-white font-bold rounded-xl hover:shadow-lg hover:shadow-brand-primary/20 transition-all duration-300"
        >
          <Plus className="w-5 h-5" />
          New Course
        </button>
      </div>

      {/* Mobile FAB */}
      <button
        onClick={() => { resetForm(); setIsModalOpen(true); }}
        className="md:hidden fixed bottom-6 right-6 w-14 h-14 bg-gradient-to-br from-brand-primary to-blue-500 text-white rounded-2xl flex items-center justify-center shadow-xl shadow-brand-primary/30 z-40 hover:scale-105 active:scale-95 transition-transform"
      >
        <Plus className="w-7 h-7" />
      </button>

      {/* Courses List */}
      <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-6 animate-stagger">
        {courses.length === 0 && (
          <div className="col-span-full text-center py-16 bg-white rounded-2xl border border-gray-100 shadow-sm">
            <div className="w-16 h-16 rounded-2xl bg-gray-100 flex items-center justify-center mx-auto mb-4">
              <BookOpen className="w-8 h-8 text-gray-300" />
            </div>
            <p className="text-gray-400 font-medium">No courses found. Create one to begin.</p>
          </div>
        )}

        {courses.map(course => (
          <div key={course.id} className="bg-white border border-gray-100 rounded-2xl overflow-hidden card-hover shadow-sm flex flex-col">
            <div className="p-6 flex-1 flex flex-col">
              <div className="flex justify-between items-start mb-4">
                <div className="w-12 h-12 bg-brand-blue-light rounded-xl flex items-center justify-center">
                  <Layers className="w-6 h-6 text-brand-primary" />
                </div>
                <div className="flex items-center gap-1.5">
                  <button 
                    onClick={() => { 
                      setIsEditing(true); 
                      setEditId(course.id);
                      setTitle(course.title);
                      setDescription(course.description || '');
                      setPrice(course.price);
                      setLevel(course.level);
                      setTopic(course.topic);
                      setIsModalOpen(true);
                    }}
                    className="p-2 text-gray-400 hover:text-brand-primary hover:bg-brand-blue-light rounded-lg transition-all"
                  >
                    <Edit2 className="w-4 h-4" />
                  </button>
                  <button 
                    onClick={() => handleDelete(course.id)}
                    className="p-2 text-gray-400 hover:text-red-500 hover:bg-red-50 rounded-lg transition-all"
                  >
                    <Trash2 className="w-4 h-4" />
                  </button>
                </div>
              </div>
              
              <h3 className="text-lg font-bold text-brand-secondary mb-2 line-clamp-2">{course.title}</h3>
              <p className="text-sm text-gray-400 mb-4 flex-1 line-clamp-3">{course.description}</p>
              
              <div className="flex flex-wrap gap-2 mt-auto pt-4 border-t border-gray-100">
                <span className="text-[10px] font-bold tracking-wider uppercase text-brand-primary bg-brand-blue-light px-2.5 py-1 rounded-md">
                  {course.topic}
                </span>
                <span className="text-[10px] font-bold tracking-wider uppercase text-emerald-600 bg-emerald-50 px-2.5 py-1 rounded-md">
                  {course.level}
                </span>
                <span className="text-[10px] font-bold tracking-wider uppercase text-amber-600 bg-amber-50 px-2.5 py-1 rounded-md ml-auto">
                  ₹{course.price.toLocaleString()}
                </span>
              </div>
            </div>
          </div>
        ))}
      </div>

      {/* Modal */}
      <Modal isOpen={isModalOpen} onClose={() => setIsModalOpen(false)} title={isEditing ? "Edit Course" : "Create New Course"}>
        <form onSubmit={handleSaveCourse} className="space-y-4">
          <div>
            <label className="block text-sm font-medium text-gray-500 mb-2">Course Title</label>
            <input
              type="text"
              required
              autoFocus
              value={title}
              onChange={(e) => setTitle(e.target.value)}
              className="w-full px-4 py-3 bg-gray-50 border border-gray-200 rounded-xl text-brand-secondary placeholder-gray-400 focus:outline-none focus:ring-2 focus:ring-brand-primary/30 focus:border-brand-primary/50 transition-all"
              placeholder="e.g. Advanced UI/UX Design"
            />
          </div>
          
          <div>
            <label className="block text-sm font-medium text-gray-500 mb-2">Description</label>
            <textarea
              required
              rows={3}
              value={description}
              onChange={(e) => setDescription(e.target.value)}
              className="w-full px-4 py-3 bg-gray-50 border border-gray-200 rounded-xl text-brand-secondary placeholder-gray-400 focus:outline-none focus:ring-2 focus:ring-brand-primary/30 focus:border-brand-primary/50 transition-all"
              placeholder="What will students learn in this course?"
            />
          </div>

          <div className="grid grid-cols-2 gap-4">
            <div>
              <label className="block text-sm font-medium text-gray-500 mb-2">Topic</label>
              <select
                value={topic}
                onChange={(e) => setTopic(e.target.value)}
                className="w-full px-4 py-3 bg-gray-50 border border-gray-200 rounded-xl text-brand-secondary focus:outline-none focus:ring-2 focus:ring-brand-primary/30 focus:border-brand-primary/50 transition-all"
              >
                <option value="General">General</option>
                <option value="Data Science">Data Science</option>
                <option value="Business">Business</option>
                <option value="Computer Science">Computer Science</option>
                <option value="Information Technology">Information Technology</option>
              </select>
            </div>
            <div>
              <label className="block text-sm font-medium text-gray-500 mb-2">Level</label>
              <select
                value={level}
                onChange={(e) => setLevel(e.target.value)}
                className="w-full px-4 py-3 bg-gray-50 border border-gray-200 rounded-xl text-brand-secondary focus:outline-none focus:ring-2 focus:ring-brand-primary/30 focus:border-brand-primary/50 transition-all"
              >
                <option value="Beginner">Beginner</option>
                <option value="Intermediate">Intermediate</option>
                <option value="Advanced">Advanced</option>
              </select>
            </div>
            <div className="col-span-2">
              <label className="block text-sm font-medium text-gray-500 mb-2">Price (INR)</label>
              <input
                type="number"
                required
                min="0"
                value={price}
                onChange={(e) => setPrice(parseFloat(e.target.value))}
                className="w-full px-4 py-3 bg-gray-50 border border-gray-200 rounded-xl text-brand-secondary placeholder-gray-400 focus:outline-none focus:ring-2 focus:ring-brand-primary/30 focus:border-brand-primary/50 transition-all"
              />
            </div>
          </div>

          <div className="flex gap-3 pt-4">
            <button type="button" onClick={() => setIsModalOpen(false)} className="flex-1 px-4 py-3 border border-gray-200 rounded-xl text-gray-500 hover:text-brand-secondary hover:bg-gray-50 transition-all font-medium">Cancel</button>
            <button type="submit" className="flex-1 px-4 py-3 bg-gradient-to-r from-brand-primary to-blue-500 text-white rounded-xl hover:shadow-lg hover:shadow-brand-primary/20 transition-all font-bold">{isEditing ? "Update Course" : "Create Course"}</button>
          </div>
        </form>
      </Modal>
    </div>
  );
}
