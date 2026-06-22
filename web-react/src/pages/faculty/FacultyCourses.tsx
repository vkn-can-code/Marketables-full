import React, { useState, useEffect } from 'react';
import { Plus, Folder, Trash2, Edit2, PlayCircle } from 'lucide-react';
import Modal from '../../components/Modal';
import ModuleTree from '../../components/ModuleTree';
import { Toast, ThemedAlert } from '../../utils/alert';

import { adminApi } from '../../services/api';

export default function FacultyCourses() {
  const [courses, setCourses] = useState<any[]>([]);
  const [isAddCourseOpen, setIsAddCourseOpen] = useState(false);
  const [newCourseTitle, setNewCourseTitle] = useState('');
  
  const [isAddModuleOpen, setIsAddModuleOpen] = useState(false);
  const [newModuleTitle, setNewModuleTitle] = useState('');
  const [activeCourseId, setActiveCourseId] = useState('');
  const [activeParentId, setActiveParentId] = useState<string | null>(null);

  const [expandedCourseId, setExpandedCourseId] = useState<string | null>(null);

  useEffect(() => {
    fetchCourses();
  }, []);

  const fetchCourses = async () => {
    try {
      const data = await adminApi.getContent();
      setCourses(data);
    } catch (err) {
      console.error(err);
    }
  };

  const handleAddCourse = async () => {
    if (!newCourseTitle) return;
    try {
      await adminApi.createCourse({ title: newCourseTitle, description: 'Course Description' });
      setNewCourseTitle('');
      setIsAddCourseOpen(false);
      fetchCourses();
    } catch (err) {
      Toast.fire({ icon: 'error', title: "Failed to create course" });
    }
  };

  const handleAddModule = async () => {
    if (!newModuleTitle || !activeCourseId) return;
    try {
      await adminApi.createModule({ title: newModuleTitle, courseId: activeCourseId, orderIndex: 0, parentId: activeParentId });
      setNewModuleTitle('');
      setIsAddModuleOpen(false);
      fetchCourses();
    } catch (err) {
      Toast.fire({ icon: 'error', title: "Failed to create module" });
    }
  };

  const handleDeleteCourse = (id: string) => {
    ThemedAlert.fire({
      title: "Delete Course?",
      text: "Are you sure you want to delete this course?",
      icon: "warning",
      showCancelButton: true,
      confirmButtonText: "Yes, delete",
      cancelButtonText: "Cancel"
    }).then((result) => {
      if (result.isConfirmed) {
        setCourses(courses.filter(c => c.id !== id));
        Toast.fire({ icon: 'success', title: "Course deleted" });
      }
    });
  };

  return (
    <div className="max-w-7xl mx-auto space-y-8">
      <div className="flex justify-between items-end">
        <div>
          <h1 className="text-3xl font-bold text-white mb-2">My Courses & Modules</h1>
          <p className="text-gray-400">Manage your course structures and view your created modules.</p>
        </div>
        <button 
          onClick={() => setIsAddCourseOpen(true)}
          className="bg-[#5eead4] hover:bg-[#4cc5b2] text-[#0B132B] px-5 py-2.5 rounded-xl font-bold flex items-center gap-2 transition-colors"
        >
          <Plus className="w-5 h-5" />
          Create Course
        </button>
      </div>

      <div className="space-y-4">
        {courses.length === 0 && (
          <div className="text-center py-12 bg-[#161616] rounded-2xl border border-white/5">
            <Folder className="w-12 h-12 text-gray-600 mx-auto mb-4" />
            <p className="text-gray-400">You haven't created any courses yet.</p>
          </div>
        )}

        {courses.map(course => (
          <div key={course.id} className="bg-[#161616] border border-white/5 rounded-2xl overflow-hidden">
            <div 
              className="p-6 flex items-center justify-between cursor-pointer hover:bg-white/5 transition-colors"
              onClick={() => setExpandedCourseId(expandedCourseId === course.id ? null : course.id)}
            >
              <div className="flex items-center gap-4">
                <div className="w-10 h-10 bg-white/5 border border-white/10 rounded-lg flex items-center justify-center">
                  <Folder className="w-5 h-5 text-[#5eead4]" />
                </div>
                <div>
                  <h3 className="text-lg font-bold text-white">{course.title}</h3>
                  <p className="text-sm text-gray-500">{course.modules.length} Modules</p>
                </div>
              </div>
              <div className="flex items-center gap-2">
                <button 
                  onClick={(e) => { e.stopPropagation(); /* Edit Course */ }}
                  className="p-2 text-gray-400 hover:text-blue-400 hover:bg-blue-400/10 rounded-lg transition-colors"
                >
                  <Edit2 className="w-4 h-4" />
                </button>
                <button 
                  onClick={(e) => { e.stopPropagation(); handleDeleteCourse(course.id); }}
                  className="p-2 text-gray-400 hover:text-red-400 hover:bg-red-400/10 rounded-lg transition-colors"
                >
                  <Trash2 className="w-4 h-4" />
                </button>
              </div>
            </div>

            {/* Modules Section */}
            {expandedCourseId === course.id && (
              <div className="bg-[#111111] border-t border-white/5 p-6">
                <div className="flex justify-between items-center mb-4">
                  <h4 className="font-semibold text-white">Folders in this Course</h4>
                  <button 
                    onClick={() => { setActiveCourseId(course.id); setActiveParentId(null); setIsAddModuleOpen(true); }}
                    className="text-sm text-[#5eead4] hover:text-white flex items-center gap-1 transition-colors"
                  >
                    <Plus className="w-4 h-4" /> Add Module
                  </button>
                </div>
                
                {course.modules.length === 0 ? (
                  <p className="text-sm text-gray-500">No modules yet.</p>
                ) : (
                  <div className="flex flex-col gap-2">
                    {course.modules.map((mod: any) => (
                      <ModuleTree 
                        key={mod.id} 
                        module={mod} 
                        courseId={course.id} 
                        onAddSubModule={(parentId, cid) => {
                          setActiveCourseId(cid);
                          setActiveParentId(parentId);
                          setIsAddModuleOpen(true);
                        }}
                        onAddVideo={(moduleId) => {
                           ThemedAlert.fire({
                             title: "Upload Video",
                             text: "Please go to the Upload Video page from the sidebar to add a video to this folder.",
                             icon: "info",
                             confirmButtonText: "Got it"
                           });
                        }}
                      />
                    ))}
                  </div>
                )}
              </div>
            )}
          </div>
        ))}
      </div>

      <Modal isOpen={isAddCourseOpen} onClose={() => setIsAddCourseOpen(false)} title="Create New Course">
        <div className="space-y-4">
          <div>
            <label className="block text-xs font-medium text-gray-400 mb-1.5">Course Title</label>
            <input 
              type="text"
              value={newCourseTitle}
              onChange={(e) => setNewCourseTitle(e.target.value)}
              className="w-full bg-[#111111] border border-white/10 rounded-xl px-4 py-3 text-white focus:outline-none focus:border-[#5eead4]/50 transition-colors"
              placeholder="e.g. Technical Analysis Masterclass"
            />
          </div>
          <div className="pt-4 flex gap-3">
            <button
              onClick={() => setIsAddCourseOpen(false)}
              className="flex-1 px-4 py-3 border border-white/10 rounded-xl text-gray-400 hover:bg-white/5 transition-colors font-medium"
            >
              Cancel
            </button>
            <button
              onClick={handleAddCourse}
              className="flex-1 px-4 py-3 bg-[#5eead4] text-[#0B132B] rounded-xl hover:bg-[#4cc5b2] transition-colors font-bold"
            >
              Create Course
            </button>
          </div>
        </div>
      </Modal>

      <Modal isOpen={isAddModuleOpen} onClose={() => setIsAddModuleOpen(false)} title="Create New Module">
        <div className="space-y-4">
          <div>
            <label className="block text-xs font-medium text-gray-400 mb-1.5">Module Title</label>
            <input 
              type="text"
              value={newModuleTitle}
              onChange={(e) => setNewModuleTitle(e.target.value)}
              className="w-full bg-[#111111] border border-white/10 rounded-xl px-4 py-3 text-white focus:outline-none focus:border-[#5eead4]/50 transition-colors"
              placeholder="e.g. Introduction"
            />
          </div>
          <div className="pt-4 flex gap-3">
            <button
              onClick={() => setIsAddModuleOpen(false)}
              className="flex-1 px-4 py-3 border border-white/10 rounded-xl text-gray-400 hover:bg-white/5 transition-colors font-medium"
            >
              Cancel
            </button>
            <button
              onClick={handleAddModule}
              className="flex-1 px-4 py-3 bg-[#5eead4] text-[#0B132B] rounded-xl hover:bg-[#4cc5b2] transition-colors font-bold"
            >
              Create Module
            </button>
          </div>
        </div>
      </Modal>
    </div>
  );
}
