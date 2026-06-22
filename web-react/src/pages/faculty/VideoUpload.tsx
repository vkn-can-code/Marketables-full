import React, { useState, useEffect } from 'react';
import { UploadCloud, Link as LinkIcon, Video, CheckCircle2 } from 'lucide-react';
import { adminApi } from '../../services/api';
import { Toast } from '../../utils/alert';

export default function VideoUpload() {
  const [uploadType, setUploadType] = useState<'youtube' | 'cloudflare'>('youtube');
  const [title, setTitle] = useState('');
  const [description, setDescription] = useState('');
  const [youtubeLink, setYoutubeLink] = useState('');
  const [course, setCourse] = useState('');
  const [module, setModule] = useState('');
  const [isFree, setIsFree] = useState(false);
  const [scheduledDate, setScheduledDate] = useState('');
  const [coursesList, setCoursesList] = useState<any[]>([]);

  useEffect(() => {
    adminApi.getContent().then(data => setCoursesList(data)).catch(console.error);
  }, []);

  const [isUploading, setIsUploading] = useState(false);
  const [uploadProgress, setUploadProgress] = useState(0);
  const [isSuccess, setIsSuccess] = useState(false);

  const handleUpload = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!course || !module || !title || !scheduledDate || !youtubeLink) return;

    setIsUploading(true);
    setIsSuccess(false);
    setUploadProgress(10); // Mock progress starts

    try {
      await adminApi.createVideo({
        title,
        videoType: uploadType.toUpperCase(),
        videoUrlOrId: youtubeLink, // Mocking cloudflare too for now
        isFree,
        moduleId: module,
        scheduledDate: scheduledDate,
        orderIndex: 0
      });
      
      setUploadProgress(100);
      setIsSuccess(true);
      
      setTimeout(() => {
        setIsSuccess(false);
        setTitle('');
        setDescription('');
        setYoutubeLink('');
        setScheduledDate('');
      }, 3000);
    } catch (err) {
      Toast.fire({ icon: 'error', title: "Failed to upload video" });
    } finally {
      setIsUploading(false);
    }
  };

  return (
    <div className="max-w-4xl mx-auto space-y-8">
      <div>
        <h1 className="text-3xl font-bold text-white mb-2">Upload Video</h1>
        <p className="text-gray-400">Add new content to your courses. You can link a YouTube video or upload a file directly.</p>
      </div>

      <div className="bg-[#161616] border border-white/5 rounded-2xl p-8 shadow-xl relative overflow-hidden">
        {/* Aesthetic glow */}
        <div className="absolute top-0 right-0 w-64 h-64 bg-[#5eead4] rounded-full blur-[100px] opacity-5 pointer-events-none"></div>

        <form onSubmit={handleUpload} className="space-y-6 relative z-10">
          
          <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
            <div>
              <label className="block text-sm font-medium text-gray-400 mb-2">Select Course</label>
              <select 
                required
                value={course}
                onChange={e => setCourse(e.target.value)}
                className="w-full bg-[#111111] border border-white/10 rounded-xl px-4 py-3 text-white focus:outline-none focus:border-[#5eead4]/50 transition-colors appearance-none"
              >
                <option value="" disabled>Select a course...</option>
                {coursesList.map(c => (
                  <option key={c.id} value={c.id}>{c.title}</option>
                ))}
              </select>
            </div>
            <div>
              <label className="block text-sm font-medium text-gray-400 mb-2">Select Module</label>
              <select 
                required
                value={module}
                onChange={e => setModule(e.target.value)}
                className="w-full bg-[#111111] border border-white/10 rounded-xl px-4 py-3 text-white focus:outline-none focus:border-[#5eead4]/50 transition-colors appearance-none"
                disabled={!course}
              >
                <option value="" disabled>Select a module...</option>
                {course && coursesList.find(c => c.id === course)?.modules.map((m: any) => (
                  <option key={m.id} value={m.id}>{m.title}</option>
                ))}
              </select>
            </div>
          </div>
          
          <div>
            <label className="block text-sm font-medium text-gray-400 mb-2">Scheduled Date (Auto-Generates Folders)</label>
            <input 
              type="datetime-local" 
              required
              value={scheduledDate}
              onChange={e => setScheduledDate(e.target.value)}
              className="w-full bg-[#111111] border border-white/10 rounded-xl px-4 py-3 text-white focus:outline-none focus:border-[#5eead4]/50 transition-colors"
            />
          </div>

          <div>
            <label className="block text-sm font-medium text-gray-400 mb-2">Video Title</label>
            <input 
              type="text" 
              required
              value={title}
              onChange={e => setTitle(e.target.value)}
              className="w-full bg-[#111111] border border-white/10 rounded-xl px-4 py-3 text-white focus:outline-none focus:border-[#5eead4]/50 transition-colors"
              placeholder="Enter a descriptive title"
            />
          </div>

          <div>
            <label className="block text-sm font-medium text-gray-400 mb-2">Description</label>
            <textarea 
              rows={3}
              value={description}
              onChange={e => setDescription(e.target.value)}
              className="w-full bg-[#111111] border border-white/10 rounded-xl px-4 py-3 text-white focus:outline-none focus:border-[#5eead4]/50 transition-colors resize-none"
              placeholder="Briefly describe what students will learn..."
            />
          </div>

          <div className="flex items-center gap-4 bg-[#111111] p-4 rounded-xl border border-white/5">
            <label className="flex items-center gap-3 cursor-pointer">
              <input 
                type="radio" 
                name="uploadType" 
                checked={uploadType === 'youtube'} 
                onChange={() => setUploadType('youtube')}
                className="w-4 h-4 text-[#5eead4] bg-gray-800 border-gray-700 focus:ring-[#5eead4] focus:ring-2"
              />
              <span className="text-white font-medium flex items-center gap-2">
                <LinkIcon className="w-4 h-4 text-red-500" /> YouTube Link
              </span>
            </label>
            <label className="flex items-center gap-3 cursor-pointer">
              <input 
                type="radio" 
                name="uploadType" 
                checked={uploadType === 'cloudflare'} 
                onChange={() => setUploadType('cloudflare')}
                className="w-4 h-4 text-[#5eead4] bg-gray-800 border-gray-700 focus:ring-[#5eead4] focus:ring-2"
              />
              <span className="text-white font-medium flex items-center gap-2">
                <UploadCloud className="w-4 h-4 text-[#5eead4]" /> Direct Upload (Cloudflare)
              </span>
            </label>
          </div>

          {uploadType === 'youtube' ? (
            <div>
              <label className="block text-sm font-medium text-gray-400 mb-2">YouTube URL</label>
              <input 
                type="url" 
                required
                value={youtubeLink}
                onChange={e => setYoutubeLink(e.target.value)}
                className="w-full bg-[#111111] border border-white/10 rounded-xl px-4 py-3 text-white focus:outline-none focus:border-[#5eead4]/50 transition-colors"
                placeholder="https://youtube.com/watch?v=..."
              />
            </div>
          ) : (
            <div className="border-2 border-dashed border-white/10 rounded-2xl p-8 text-center hover:bg-white/5 hover:border-[#5eead4]/30 transition-all cursor-pointer">
              <Video className="w-12 h-12 text-gray-500 mx-auto mb-4" />
              <p className="text-white font-medium mb-1">Click to browse or drag video here</p>
              <p className="text-xs text-gray-500 mb-4">MP4, WebM up to 2GB</p>
              <div className="inline-block bg-white/10 px-4 py-2 rounded-lg text-sm text-gray-300">
                Browse Files
              </div>
            </div>
          )}

          <div className="flex items-center justify-between p-4 bg-white/5 border border-white/10 rounded-xl">
            <div>
              <p className="text-white font-medium">Free Preview</p>
              <p className="text-xs text-gray-400">Allow free users to watch this video without a subscription.</p>
            </div>
            <label className="relative inline-flex items-center cursor-pointer">
              <input type="checkbox" className="sr-only peer" checked={isFree} onChange={(e) => setIsFree(e.target.checked)} />
              <div className="w-11 h-6 bg-gray-700 peer-focus:outline-none rounded-full peer peer-checked:after:translate-x-full peer-checked:after:border-white after:content-[''] after:absolute after:top-[2px] after:left-[2px] after:bg-white after:border-gray-300 after:border after:rounded-full after:h-5 after:w-5 after:transition-all peer-checked:bg-[#5eead4]"></div>
            </label>
          </div>

          <div className="pt-6 border-t border-white/5">
            {isUploading ? (
              <div className="space-y-3">
                <div className="flex justify-between text-sm">
                  <span className="text-gray-400">Processing Video...</span>
                  <span className="text-[#5eead4] font-bold">{uploadProgress}%</span>
                </div>
                <div className="w-full bg-[#111111] rounded-full h-2 border border-white/10 overflow-hidden">
                  <div className="bg-[#5eead4] h-2 rounded-full transition-all duration-300" style={{ width: `${uploadProgress}%` }}></div>
                </div>
              </div>
            ) : isSuccess ? (
              <div className="bg-green-500/10 border border-green-500/20 text-green-400 p-4 rounded-xl flex items-center justify-center gap-2 font-medium">
                <CheckCircle2 className="w-5 h-5" />
                Video Published Successfully!
              </div>
            ) : (
              <button 
                type="submit"
                className="w-full py-4 bg-[#5eead4] hover:bg-[#4cc5b2] text-[#0B132B] font-bold rounded-xl transition-colors shadow-[0_0_15px_rgba(94,234,212,0.2)]"
              >
                Publish Video
              </button>
            )}
          </div>
        </form>
      </div>
    </div>
  );
}
