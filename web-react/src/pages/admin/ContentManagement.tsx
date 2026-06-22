import React, { useEffect, useState } from 'react';
import { Plus, Folder, Trash2, Edit2, PlayCircle, Video, FileVideo, PlusCircle } from 'lucide-react';
import { adminApi } from '../../services/api';
import Modal from '../../components/Modal';
import ModuleTree from '../../components/ModuleTree';
import { Toast, ThemedAlert } from '../../utils/alert';

export default function ContentManagement() {
  const [courses, setCourses] = useState<any[]>([]);
  
  // Course State
  const [isCourseModalOpen, setIsCourseModalOpen] = useState(false);
  const [newCourseTitle, setNewCourseTitle] = useState('');
  
  // Module State
  const [isModuleModalOpen, setIsModuleModalOpen] = useState(false);
  const [newModuleTitle, setNewModuleTitle] = useState('');
  const [activeCourseId, setActiveCourseId] = useState('');
  const [activeParentId, setActiveParentId] = useState<string | null>(null);

  // Video State
  const [isVideoModalOpen, setIsVideoModalOpen] = useState(false);
  const [selectedModuleId, setSelectedModuleId] = useState('');
  const [videoTitle, setVideoTitle] = useState('');
  const [videoType, setVideoType] = useState('CLOUDFLARE');
  const [videoUrlOrId, setVideoUrlOrId] = useState('');
  const [isFree, setIsFree] = useState(false);
  const [scheduledDate, setScheduledDate] = useState('');

  // Accordion State
  const [expandedCourseId, setExpandedCourseId] = useState<string | null>(null);

  useEffect(() => {
    fetchContent();
  }, []);

  const fetchContent = () => {
    adminApi.getContent()
      .then(data => setCourses(data))
      .catch(err => console.error('Failed to fetch content', err));
  };

  const handleCreateCourse = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!newCourseTitle.trim()) return;
    try {
      await adminApi.createCourse({ title: newCourseTitle, description: 'Course Description' });
      setIsCourseModalOpen(false);
      setNewCourseTitle('');
      fetchContent();
    } catch (e) {
      Toast.fire({ icon: 'error', title: "Error creating course" });
    }
  };

  const handleCreateModule = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!newModuleTitle.trim() || !activeCourseId) return;
    try {
      await adminApi.createModule({
        title: newModuleTitle,
        courseId: activeCourseId,
        orderIndex: 0,
        parentId: activeParentId
      });
      setIsModuleModalOpen(false);
      setNewModuleTitle('');
      fetchContent();
    } catch (e) {
      Toast.fire({ icon: 'error', title: "Error creating module" });
    }
  };

  const handleCreateVideo = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!videoTitle.trim() || !videoUrlOrId.trim() || !scheduledDate) {
        Toast.fire({ icon: 'error', title: "Title, Video URL, and Scheduled Date are required!" });
        return;
    }

    try {
      await adminApi.createVideo({
        title: videoTitle,
        videoType,
        videoUrlOrId,
        orderIndex: 0,
        isFree,
        moduleId: selectedModuleId,
        scheduledDate: new Date(scheduledDate).toISOString(),
      });
      setIsVideoModalOpen(false);
      setVideoTitle('');
      setVideoUrlOrId('');
      setScheduledDate('');
      fetchContent();
      Toast.fire({ icon: 'success', title: "Video posted successfully" });
    } catch (e) {
      Toast.fire({ icon: 'error', title: "Error posting video" });
    }
  };

  const openVideoModal = (moduleId: string) => {
    setSelectedModuleId(moduleId);
    setVideoTitle('');
    setVideoType('CLOUDFLARE');
    setVideoUrlOrId('');
    setIsFree(false);
    setScheduledDate('');
    setIsVideoModalOpen(true);
  };

  const handleDeleteCourse = async (id: string) => {
    const result = await ThemedAlert.fire({
      icon: 'warning',
      title: 'Delete Course?',
      text: 'Are you sure you want to delete this course and all its content?',
      showCancelButton: true,
      confirmButtonText: 'Yes, delete',
      cancelButtonText: 'Cancel',
      customClass: {
        confirmButton: 'bg-red-500 text-white font-bold px-6 py-2.5 rounded-xl hover:bg-red-600',
        cancelButton: 'bg-[#333333] text-white font-medium px-6 py-2.5 rounded-xl ml-3 hover:bg-[#444444]',
        popup: 'border border-white/10 rounded-2xl bg-[#161616]',
      },
      buttonsStyling: false,
    });

    if (result.isConfirmed) {
      try {
        await adminApi.deleteCourse(id);
        Toast.fire({ icon: 'success', title: 'Course deleted successfully' });
        fetchContent();
      } catch (e) {
        Toast.fire({ icon: 'error', title: 'Failed to delete course' });
      }
    }
  };

  const handleDeleteModule = async (id: string) => {
    const result = await ThemedAlert.fire({
      icon: 'warning',
      title: 'Delete Module?',
      text: 'Are you sure you want to delete this module?',
      showCancelButton: true,
      confirmButtonText: 'Yes, delete',
      cancelButtonText: 'Cancel',
      customClass: {
        confirmButton: 'bg-red-500 text-white font-bold px-6 py-2.5 rounded-xl hover:bg-red-600',
        cancelButton: 'bg-[#333333] text-white font-medium px-6 py-2.5 rounded-xl ml-3 hover:bg-[#444444]',
        popup: 'border border-white/10 rounded-2xl bg-[#161616]',
      },
      buttonsStyling: false,
    });

    if (result.isConfirmed) {
      try {
        await adminApi.deleteModule(id);
        Toast.fire({ icon: 'success', title: 'Module deleted successfully' });
        fetchContent();
      } catch (e) {
        Toast.fire({ icon: 'error', title: 'Failed to delete module' });
      }
    }
  };

  const handleDeleteVideo = async (id: string) => {
    const result = await ThemedAlert.fire({
      icon: 'warning',
      title: 'Delete Video?',
      text: 'Are you sure you want to delete this video?',
      showCancelButton: true,
      confirmButtonText: 'Yes, delete',
      cancelButtonText: 'Cancel',
      customClass: {
        confirmButton: 'bg-red-500 text-white font-bold px-6 py-2.5 rounded-xl hover:bg-red-600',
        cancelButton: 'bg-[#333333] text-white font-medium px-6 py-2.5 rounded-xl ml-3 hover:bg-[#444444]',
        popup: 'border border-white/10 rounded-2xl bg-[#161616]',
      },
      buttonsStyling: false,
    });

    if (result.isConfirmed) {
      try {
        await adminApi.deleteVideo(id);
        Toast.fire({ icon: 'success', title: 'Video deleted successfully' });
        fetchContent();
      } catch (e) {
        Toast.fire({ icon: 'error', title: 'Failed to delete video' });
      }
    }
  };

  return (
    <div className="max-w-7xl mx-auto space-y-8">
      <div className="flex justify-between items-end">
        <div>
          <h1 className="text-2xl font-bold text-white mb-2">Content Management</h1>
          <p className="text-gray-400">Upload video files, organize tracks, and set prerequisites.</p>
        </div>
        <button 
          onClick={() => setIsCourseModalOpen(true)}
          className="flex items-center gap-2 px-4 py-2 bg-[#E2F835] text-[#111111] font-bold rounded-lg hover:bg-[#c9dc2e] transition-colors"
        >
          <Plus className="w-5 h-5" />
          New Course
        </button>
      </div>

      <div className="space-y-4">
        {courses.length === 0 && (
          <div className="text-center py-12 bg-[#161616] rounded-2xl border border-white/5">
            <Folder className="w-12 h-12 text-gray-600 mx-auto mb-4" />
            <p className="text-gray-400">No courses found. Create a course to begin.</p>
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
                  <Folder className="w-5 h-5 text-[#E2F835]" />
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
                <div className="flex justify-between items-center mb-6">
                  <h4 className="font-semibold text-white">Folders in {course.title}</h4>
                  <button 
                    onClick={() => { setActiveCourseId(course.id); setActiveParentId(null); setIsModuleModalOpen(true); }}
                    className="text-sm text-[#E2F835] hover:text-[#c9dc2e] flex items-center gap-1 transition-colors"
                  >
                    <Plus className="w-4 h-4" /> Add Module
                  </button>
                </div>
                
                {course.modules.length === 0 ? (
                  <p className="text-sm text-gray-500 text-center py-4">No modules yet.</p>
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
                          setIsModuleModalOpen(true);
                        }}
                        onAddVideo={(moduleId) => openVideoModal(moduleId)}
                        onDeleteModule={handleDeleteModule}
                        onDeleteVideo={handleDeleteVideo}
                      />
                    ))}
                  </div>
                )}
              </div>
            )}
          </div>
        ))}
      </div>

      {/* New Course Modal */}
      <Modal isOpen={isCourseModalOpen} onClose={() => setIsCourseModalOpen(false)} title="Create New Course">
        <form onSubmit={handleCreateCourse} className="space-y-4">
          <div>
            <label className="block text-sm font-medium text-gray-400 mb-2">Course Title</label>
            <input
              type="text"
              required
              autoFocus
              value={newCourseTitle}
              onChange={(e) => setNewCourseTitle(e.target.value)}
              className="w-full px-4 py-3 bg-[#111111] border border-white/10 rounded-xl text-white placeholder-gray-500 focus:outline-none focus:ring-2 focus:ring-[#E2F835] transition-all"
              placeholder="e.g. Technical Analysis Masterclass"
            />
          </div>
          <div className="flex gap-3 pt-4">
            <button type="button" onClick={() => setIsCourseModalOpen(false)} className="flex-1 px-4 py-3 border border-white/10 rounded-xl text-gray-400 hover:text-white hover:bg-white/5 transition-all font-medium">Cancel</button>
            <button type="submit" className="flex-1 px-4 py-3 bg-[#E2F835] text-[#111111] rounded-xl hover:bg-[#d0e52b] transition-all font-bold">Create Course</button>
          </div>
        </form>
      </Modal>

      {/* New Module Modal */}
      <Modal isOpen={isModuleModalOpen} onClose={() => setIsModuleModalOpen(false)} title="Create New Module">
        <form onSubmit={handleCreateModule} className="space-y-4">
          <div>
            <label className="block text-sm font-medium text-gray-400 mb-2">Module Title</label>
            <input
              type="text"
              required
              autoFocus
              value={newModuleTitle}
              onChange={(e) => setNewModuleTitle(e.target.value)}
              className="w-full px-4 py-3 bg-[#111111] border border-white/10 rounded-xl text-white placeholder-gray-500 focus:outline-none focus:ring-2 focus:ring-[#E2F835] transition-all"
              placeholder="e.g. Candlestick Basics"
            />
          </div>
          <div className="flex gap-3 pt-4">
            <button type="button" onClick={() => setIsModuleModalOpen(false)} className="flex-1 px-4 py-3 border border-white/10 rounded-xl text-gray-400 hover:text-white hover:bg-white/5 transition-all font-medium">Cancel</button>
            <button type="submit" className="flex-1 px-4 py-3 bg-[#E2F835] text-[#111111] rounded-xl hover:bg-[#d0e52b] transition-all font-bold">Create Module</button>
          </div>
        </form>
      </Modal>

      {/* Post Video Modal */}
      <Modal isOpen={isVideoModalOpen} onClose={() => setIsVideoModalOpen(false)} title="Post Video to Module">
        <form onSubmit={handleCreateVideo} className="space-y-4">
          <div>
            <label className="block text-sm font-medium text-gray-400 mb-2">Video Title</label>
            <input
              type="text"
              required
              autoFocus
              value={videoTitle}
              onChange={(e) => setVideoTitle(e.target.value)}
              className="w-full px-4 py-3 bg-[#111111] border border-white/10 rounded-xl text-white placeholder-gray-500 focus:outline-none focus:ring-2 focus:ring-[#E2F835] transition-all"
              placeholder="e.g. Introduction to Calls and Puts"
            />
          </div>
          
          <div className="grid grid-cols-2 gap-4">
            <div>
              <label className="block text-sm font-medium text-gray-400 mb-2">Video Provider</label>
              <select
                value={videoType}
                onChange={(e) => setVideoType(e.target.value)}
                className="w-full px-4 py-3 bg-[#111111] border border-white/10 rounded-xl text-white focus:outline-none focus:ring-2 focus:ring-[#E2F835] transition-all"
              >
                <option value="CLOUDFLARE">Cloudflare Stream</option>
                <option value="YOUTUBE">YouTube</option>
              </select>
            </div>
            <div>
              <label className="block text-sm font-medium text-gray-400 mb-2">Scheduled Timeline Date</label>
              <input
                type="date"
                required
                value={scheduledDate}
                onChange={(e) => setScheduledDate(e.target.value)}
                className="w-full px-4 py-3 bg-[#111111] border border-white/10 rounded-xl text-white focus:outline-none focus:ring-2 focus:ring-[#E2F835] transition-all [color-scheme:dark]"
              />
            </div>
          </div>

          <div>
            <label className="block text-sm font-medium text-gray-400 mb-2">Video URL or ID</label>
            <input
              type="text"
              required
              value={videoUrlOrId}
              onChange={(e) => setVideoUrlOrId(e.target.value)}
              className="w-full px-4 py-3 bg-[#111111] border border-white/10 rounded-xl text-white placeholder-gray-500 focus:outline-none focus:ring-2 focus:ring-[#E2F835] transition-all"
              placeholder={videoType === 'YOUTUBE' ? 'https://youtube.com/watch?v=...' : 'Cloudflare Video ID'}
            />
          </div>

          <label className="flex items-center gap-3 p-4 bg-[#111111] border border-white/10 rounded-xl cursor-pointer">
            <input
              type="checkbox"
              checked={isFree}
              onChange={(e) => setIsFree(e.target.checked)}
              className="w-5 h-5 accent-[#E2F835] rounded bg-transparent border-white/20"
            />
            <span className="text-white text-sm font-medium">Make this video free (Unlocks immediately)</span>
          </label>

          <div className="flex gap-3 pt-4">
            <button type="button" onClick={() => setIsVideoModalOpen(false)} className="flex-1 px-4 py-3 border border-white/10 rounded-xl text-gray-400 hover:text-white hover:bg-white/5 transition-all font-medium">Cancel</button>
            <button type="submit" className="flex-1 px-4 py-3 bg-[#E2F835] text-[#111111] rounded-xl hover:bg-[#d0e52b] transition-all font-bold">Post Video</button>
          </div>
        </form>
      </Modal>
    </div>
  );
}
