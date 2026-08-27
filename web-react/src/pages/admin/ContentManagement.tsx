import React, { useEffect, useState } from 'react';
import { Plus, Folder, Trash2, Edit2, PlayCircle, Video, FileVideo, PlusCircle } from 'lucide-react';
import { adminApi, studentApi } from '../../services/api';
import Modal from '../../components/Modal';
import ModuleTree from '../../components/ModuleTree';
import { Toast, ThemedAlert } from '../../utils/alert';
import ReactPlayer from 'react-player';
const Player = ReactPlayer as any;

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

  const [isEditModuleModalOpen, setIsEditModuleModalOpen] = useState(false);
  const [editModuleId, setEditModuleId] = useState('');
  const [editModuleTitle, setEditModuleTitle] = useState('');

  // Video State
  const [isVideoModalOpen, setIsVideoModalOpen] = useState(false);
  const [selectedModuleId, setSelectedModuleId] = useState('');
  const [videoTitle, setVideoTitle] = useState('');
  const [videoType, setVideoType] = useState('CLOUDFLARE');
  const [videoFile, setVideoFile] = useState<File | null>(null);
  const [isUploading, setIsUploading] = useState(false);
  const [uploadProgress, setUploadProgress] = useState(0);
  const [isFree, setIsFree] = useState(false);
  const [scheduledDate, setScheduledDate] = useState('');

  // Accordion State
  const [expandedCourseId, setExpandedCourseId] = useState<string | null>(null);

  // Watch Video State
  const [isWatchModalOpen, setIsWatchModalOpen] = useState(false);
  const [watchStreamUrl, setWatchStreamUrl] = useState('');
  const [watchTitle, setWatchTitle] = useState('');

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
      const currentMonth = new Date().toLocaleString('default', { month: 'long' });
      const currentYear = new Date().getFullYear();
      await adminApi.createProgram({ 
        title: newCourseTitle, 
        description: 'Program Description',
        monthName: currentMonth,
        year: currentYear
      });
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
        programId: activeCourseId,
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

  const handleEditModuleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!editModuleTitle.trim() || !editModuleId) return;
    try {
      await adminApi.editModule(editModuleId, editModuleTitle);
      setIsEditModuleModalOpen(false);
      setEditModuleTitle('');
      setEditModuleId('');
      fetchContent();
      Toast.fire({ icon: 'success', title: 'Module renamed successfully' });
    } catch (e) {
      Toast.fire({ icon: 'error', title: 'Failed to rename module' });
    }
  };

  const handleCreateVideo = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!videoTitle.trim() || !scheduledDate) {
        Toast.fire({ icon: 'error', title: "Title and Scheduled Date are required!" });
        return;
    }
    
    if (!videoFile) {
        Toast.fire({ icon: 'error', title: "Please select a video file to upload." });
        return;
    }

    try {
      setIsUploading(true);
      setUploadProgress(0);

      // 1. Get Direct Upload URL from our backend
      const uploadData = await adminApi.getCloudflareUploadUrl();
      const { uploadURL, uid } = uploadData;

      // 2. Upload file to Cloudflare
      await new Promise<void>((resolve, reject) => {
        const xhr = new XMLHttpRequest();
        xhr.open('POST', uploadURL, true);
        
        // Cloudflare requires uploading as FormData if direct upload, wait actually it's a multipart form data
        // https://developers.cloudflare.com/stream/uploading-videos/direct-creator-uploads/
        // Actually, TUS is recommended but direct upload can take multipart form data
        const formData = new FormData();
        formData.append('file', videoFile);

        xhr.upload.onprogress = (event) => {
          if (event.lengthComputable) {
            const percentComplete = Math.round((event.loaded / event.total) * 100);
            setUploadProgress(percentComplete);
          }
        };

        xhr.onload = () => {
          if (xhr.status >= 200 && xhr.status < 300) {
            resolve();
          } else {
            reject(new Error('Cloudflare upload failed: ' + xhr.responseText));
          }
        };

        xhr.onerror = () => reject(new Error('Network error during upload'));
        
        xhr.send(formData);
      });

      // 3. Create video record in our database
      await adminApi.createVideo({
        title: videoTitle,
        videoType: 'CLOUDFLARE',
        videoUrlOrId: uid, // Use Cloudflare UID
        orderIndex: 0,
        isFree,
        moduleId: selectedModuleId,
        scheduledDate: new Date(scheduledDate).toISOString(),
      });
      
      setIsVideoModalOpen(false);
      setVideoTitle('');
      setVideoFile(null);
      setScheduledDate('');
      fetchContent();
      Toast.fire({ icon: 'success', title: "Video uploaded and posted successfully" });
    } catch (e: any) {
      console.error(e);
      Toast.fire({ icon: 'error', title: e.message || "Error posting video" });
    } finally {
      setIsUploading(false);
      setUploadProgress(0);
    }
  };

  const handleWatchVideo = async (videoId: string, title: string = '') => {
    setWatchTitle(title);
    setIsWatchModalOpen(true);
    setWatchStreamUrl('');
    try {
      const data = await studentApi.getStreamToken(videoId);
      setWatchStreamUrl(data.streamUrl);
    } catch (e) {
      Toast.fire({ icon: 'error', title: 'Failed to load video' });
      setIsWatchModalOpen(false);
    }
  };

  const openVideoModal = (moduleId: string) => {
    setSelectedModuleId(moduleId);
    setVideoTitle('');
    setVideoFile(null);
    setIsUploading(false);
    setUploadProgress(0);
    setVideoType('CLOUDFLARE');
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
          <h1 className="text-3xl font-extrabold text-[#111111] mb-1">Content Management</h1>
          <p className="text-[14px] text-gray-500 font-medium">Upload video files, organize tracks, and set prerequisites.</p>
        </div>
        <button 
          onClick={() => setIsCourseModalOpen(true)}
          className="flex items-center gap-2 px-6 py-2.5 bg-[#E2F835] text-[#111111] font-bold rounded-xl hover:bg-[#d4e92b] transition-colors shadow-sm"
        >
          <Plus className="w-5 h-5" />
          New Course
        </button>
      </div>

      <div className="space-y-4">
        {courses.length === 0 && (
          <div className="text-center py-12 bg-white rounded-2xl border border-gray-100 shadow-sm">
            <Folder className="w-12 h-12 text-gray-400 mx-auto mb-4" />
            <p className="text-gray-500 font-medium">No courses found. Create a course to begin.</p>
          </div>
        )}

        {courses.map(course => (
          <div key={course.id} className={`bg-white rounded-2xl overflow-hidden transition-all duration-300 ${expandedCourseId === course.id ? 'border border-blue-200 shadow-md' : 'border border-gray-100 shadow-sm hover:border-gray-200 hover:shadow-md'}`}>
            <div 
              className={`p-5 flex items-center justify-between cursor-pointer transition-colors ${expandedCourseId === course.id ? 'bg-[#F8FAFC]' : 'hover:bg-gray-50/50'}`}
              onClick={() => setExpandedCourseId(expandedCourseId === course.id ? null : course.id)}
            >
              <div className="flex items-center gap-4">
                <div className={`w-12 h-12 rounded-xl flex items-center justify-center transition-colors ${expandedCourseId === course.id ? 'bg-blue-100 text-blue-600' : 'bg-[#F4F7FE] text-blue-500'}`}>
                  <Folder className="w-6 h-6 fill-current opacity-20 absolute" />
                  <Folder className="w-6 h-6 relative z-10" />
                </div>
                <div>
                  <h3 className={`text-[16px] font-bold transition-colors ${expandedCourseId === course.id ? 'text-[#111111]' : 'text-[#111111]'}`}>{course.title}</h3>
                  <p className="text-[13px] font-medium text-gray-500 mt-0.5">{course.modules.length} Modules</p>
                </div>
              </div>
              <div className="flex items-center gap-1">
                <button 
                  onClick={(e) => { e.stopPropagation(); /* Edit Course */ }}
                  className="p-2 text-gray-300 hover:text-blue-500 rounded-lg transition-colors"
                >
                  <Edit2 className="w-[18px] h-[18px]" />
                </button>
                <button 
                  onClick={(e) => { e.stopPropagation(); handleDeleteCourse(course.id); }}
                  className="p-2 text-gray-300 hover:text-red-500 rounded-lg transition-colors"
                >
                  <Trash2 className="w-[18px] h-[18px]" />
                </button>
              </div>
            </div>

            {/* Modules Section */}
            {expandedCourseId === course.id && (
              <div className="bg-[#FAFBFC] border-t border-gray-100 p-6 shadow-inner">
                <div className="flex justify-between items-center mb-6">
                  <h4 className="font-bold text-brand-secondary text-lg">Folders in {course.title}</h4>
                  <button 
                    onClick={() => { setActiveCourseId(course.id); setActiveParentId(null); setIsModuleModalOpen(true); }}
                    className="text-sm text-brand-primary hover:text-blue-700 font-bold flex items-center gap-1 transition-colors px-3 py-1.5 hover:bg-brand-blue-light rounded-lg"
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
                        programId={course.id} 
                        onAddSubModule={(parentId, cid) => {
                          setActiveCourseId(cid);
                          setActiveParentId(parentId);
                          setIsModuleModalOpen(true);
                        }}
                        onAddVideo={(moduleId) => openVideoModal(moduleId)}
                        onDeleteModule={handleDeleteModule}
                        onDeleteVideo={handleDeleteVideo}
                        onWatchVideo={handleWatchVideo}
                        onEditModule={(id, currentTitle) => {
                          setEditModuleId(id);
                          setEditModuleTitle(currentTitle);
                          setIsEditModuleModalOpen(true);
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

      {/* New Course Modal */}
      <Modal isOpen={isCourseModalOpen} onClose={() => setIsCourseModalOpen(false)} title="Create New Course">
        <form onSubmit={handleCreateCourse} className="space-y-4">
          <div>
            <label className="block text-sm font-bold text-brand-secondary mb-2">Course Title</label>
            <input
              type="text"
              required
              autoFocus
              value={newCourseTitle}
              onChange={(e) => setNewCourseTitle(e.target.value)}
              className="w-full px-4 py-3 bg-white border border-gray-200 rounded-xl text-brand-secondary placeholder-gray-400 focus:outline-none focus:ring-4 focus:ring-brand-primary/10 focus:border-brand-primary transition-all shadow-sm hover:border-gray-300"
              placeholder="e.g. Technical Analysis Masterclass"
            />
          </div>
          <div className="flex gap-3 pt-4">
            <button type="button" onClick={() => setIsCourseModalOpen(false)} className="flex-1 px-4 py-3 border border-gray-200 rounded-xl text-brand-secondary bg-white hover:bg-gray-50 transition-all font-bold shadow-sm">Cancel</button>
            <button type="submit" className="flex-1 px-4 py-3 bg-brand-primary hover:bg-brand-secondary text-white rounded-xl shadow-md shadow-brand-primary/30 hover:shadow-lg hover:shadow-brand-primary/40 transition-all font-bold">Create Course</button>
          </div>
        </form>
      </Modal>

      {/* New Module Modal */}
      <Modal isOpen={isModuleModalOpen} onClose={() => setIsModuleModalOpen(false)} title="Create New Module">
        <form onSubmit={handleCreateModule} className="space-y-4">
          <div>
            <label className="block text-sm font-bold text-brand-secondary mb-2">Module Title</label>
            <input
              type="text"
              required
              autoFocus
              value={newModuleTitle}
              onChange={(e) => setNewModuleTitle(e.target.value)}
              className="w-full px-4 py-3 bg-white border border-gray-200 rounded-xl text-brand-secondary placeholder-gray-400 focus:outline-none focus:ring-4 focus:ring-brand-primary/10 focus:border-brand-primary transition-all shadow-sm hover:border-gray-300"
              placeholder="e.g. Candlestick Basics"
            />
          </div>
          <div className="flex gap-3 pt-4">
            <button type="button" onClick={() => setIsModuleModalOpen(false)} className="flex-1 px-4 py-3 border border-gray-200 rounded-xl text-brand-secondary bg-white hover:bg-gray-50 transition-all font-bold shadow-sm">Cancel</button>
            <button type="submit" className="flex-1 px-4 py-3 bg-brand-primary hover:bg-brand-secondary text-white rounded-xl shadow-md shadow-brand-primary/30 hover:shadow-lg hover:shadow-brand-primary/40 transition-all font-bold">Create Module</button>
          </div>
        </form>
      </Modal>

      {/* Edit Module Modal */}
      <Modal isOpen={isEditModuleModalOpen} onClose={() => setIsEditModuleModalOpen(false)} title="Rename Folder">
        <form onSubmit={handleEditModuleSubmit} className="space-y-4">
          <div>
            <label className="block text-sm font-bold text-brand-secondary mb-2">Folder Title</label>
            <input
              type="text"
              required
              autoFocus
              value={editModuleTitle}
              onChange={(e) => setEditModuleTitle(e.target.value)}
              className="w-full px-4 py-3 bg-white border border-gray-200 rounded-xl text-brand-secondary placeholder-gray-400 focus:outline-none focus:ring-4 focus:ring-brand-primary/10 focus:border-brand-primary transition-all shadow-sm hover:border-gray-300"
            />
          </div>
          <div className="flex gap-3 pt-4">
            <button type="button" onClick={() => setIsEditModuleModalOpen(false)} className="flex-1 px-4 py-3 border border-gray-200 rounded-xl text-brand-secondary bg-white hover:bg-gray-50 transition-all font-bold shadow-sm">Cancel</button>
            <button type="submit" className="flex-1 px-4 py-3 bg-brand-primary hover:bg-brand-secondary text-white rounded-xl shadow-md shadow-brand-primary/30 hover:shadow-lg hover:shadow-brand-primary/40 transition-all font-bold">Save Changes</button>
          </div>
        </form>
      </Modal>

      {/* Post Video Modal */}
      <Modal isOpen={isVideoModalOpen} onClose={() => setIsVideoModalOpen(false)} title="Post Video to Module">
        <form onSubmit={handleCreateVideo} className="space-y-4">
          <div>
            <label className="block text-[13px] font-extrabold text-[#111111] mb-2">Video Title</label>
            <input
              type="text"
              required
              autoFocus
              value={videoTitle}
              onChange={(e) => setVideoTitle(e.target.value)}
              className="w-full px-4 py-3 bg-white border border-gray-200 rounded-xl text-[#111111] placeholder-gray-400 focus:outline-none focus:ring-2 focus:ring-blue-500/20 focus:border-blue-500 transition-all shadow-sm"
              placeholder="e.g. Introduction to Calls and Puts"
            />
          </div>
          
          <div>
            <label className="block text-[13px] font-extrabold text-[#111111] mb-2">Scheduled Timeline Date</label>
            <input
              type="date"
              required
              value={scheduledDate}
              onChange={(e) => setScheduledDate(e.target.value)}
              className="w-full px-4 py-3 bg-white border border-gray-200 rounded-xl text-[#111111] focus:outline-none focus:ring-2 focus:ring-blue-500/20 focus:border-blue-500 transition-all shadow-sm"
            />
          </div>

          <div>
            <label className="block text-[13px] font-extrabold text-[#111111] mb-2">Select Video File</label>
            <input
              type="file"
              accept="video/*"
              required
              onChange={(e) => setVideoFile(e.target.files?.[0] || null)}
              className="w-full px-4 py-3 bg-white border border-gray-200 rounded-xl text-[#111111] focus:outline-none focus:ring-2 focus:ring-blue-500/20 focus:border-blue-500 transition-all shadow-sm"
            />
          </div>

          <label className="flex items-center gap-3 p-4 bg-white border border-gray-200 rounded-xl cursor-pointer hover:border-blue-500/50 transition-all shadow-sm">
            <input
              type="checkbox"
              checked={isFree}
              onChange={(e) => setIsFree(e.target.checked)}
              className="w-5 h-5 accent-blue-600 rounded cursor-pointer"
            />
            <span className="text-[#111111] text-[13px] font-extrabold">Make this video free (Unlocks immediately)</span>
          </label>
          
          {isUploading && (
            <div className="w-full bg-gray-200 rounded-full h-2.5 mt-2">
              <div className="bg-brand-primary h-2.5 rounded-full transition-all duration-300" style={{ width: `${uploadProgress}%` }}></div>
              <p className="text-xs text-center mt-2 text-gray-500 font-medium">Uploading: {uploadProgress}%</p>
            </div>
          )}

          <div className="flex gap-4 pt-4">
            <button type="button" disabled={isUploading} onClick={() => setIsVideoModalOpen(false)} className="flex-1 px-4 py-3.5 border border-gray-200 rounded-xl text-[#111111] bg-white hover:bg-gray-50 transition-all font-extrabold disabled:opacity-50">Cancel</button>
            <button type="submit" disabled={isUploading} className="flex-1 px-4 py-3.5 bg-[#0B57D0] hover:bg-[#0842a0] text-white rounded-xl transition-all font-extrabold flex items-center justify-center disabled:opacity-50">
              {isUploading ? 'Uploading...' : 'Upload & Post Video'}
            </button>
          </div>
        </form>
      </Modal>

      {/* Watch Video Modal */}
      <Modal isOpen={isWatchModalOpen} onClose={() => setIsWatchModalOpen(false)} title={`Watching: ${watchTitle}`}>
        <div className="aspect-video w-full bg-black rounded-xl overflow-hidden shadow-inner">
          {watchStreamUrl ? (
            watchStreamUrl.includes('videodelivery.net') ? (
              <iframe
                src={watchStreamUrl}
                style={{ border: 'none', position: 'absolute', top: 0, left: 0, height: '100%', width: '100%' }}
                allow="accelerometer; gyroscope; autoplay; encrypted-media; picture-in-picture;"
                allowFullScreen={true}
              />
            ) : (
              <Player
                url={watchStreamUrl}
                width="100%"
                height="100%"
                controls
                playing
                config={{
                  file: {
                    forceHLS: watchStreamUrl.includes('.m3u8'),
                    attributes: {
                      controlsList: 'nodownload'
                    }
                  }
                } as any}
              />
            )
          ) : (
            <div className="w-full h-full flex items-center justify-center">
              <div className="animate-spin rounded-full h-12 w-12 border-t-2 border-b-2 border-brand-primary"></div>
            </div>
          )}
        </div>
        <div className="flex justify-end pt-4">
          <button 
            type="button" 
            onClick={() => setIsWatchModalOpen(false)} 
            className="px-6 py-3 bg-gray-100 hover:bg-gray-200 text-brand-secondary rounded-xl font-bold transition-all shadow-sm"
          >
            Close Player
          </button>
        </div>
      </Modal>
    </div>
  );
}
