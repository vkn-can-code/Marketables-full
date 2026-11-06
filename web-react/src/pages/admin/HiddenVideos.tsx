import React, { useEffect, useState } from 'react';
import { 
  EyeOff, 
  Calendar, 
  Clock, 
  RotateCcw, 
  Trash2, 
  Search, 
  PlayCircle, 
  AlertCircle, 
  Folder,
  Layers,
  Sparkles,
  ArrowRight
} from 'lucide-react';
import { adminApi, studentApi } from '../../services/api';
import Modal from '../../components/Modal';
import { Toast, ThemedAlert } from '../../utils/alert';
import ReactPlayer from 'react-player';

const Player = ReactPlayer as any;

export default function HiddenVideos() {
  const [hiddenVideos, setHiddenVideos] = useState<any[]>([]);
  const [loading, setLoading] = useState(true);
  const [searchQuery, setSearchQuery] = useState('');
  const [selectedCourseFilter, setSelectedCourseFilter] = useState('ALL');

  // Watch Modal State
  const [isWatchModalOpen, setIsWatchModalOpen] = useState(false);
  const [watchStreamUrl, setWatchStreamUrl] = useState('');
  const [watchTitle, setWatchTitle] = useState('');

  // Extend Modal State
  const [isExtendModalOpen, setIsExtendModalOpen] = useState(false);
  const [selectedVideo, setSelectedVideo] = useState<any>(null);

  useEffect(() => {
    fetchHiddenVideos();
  }, []);

  const fetchHiddenVideos = () => {
    setLoading(true);
    adminApi.getHiddenVideos()
      .then(data => {
        setHiddenVideos(data);
        setLoading(false);
      })
      .catch(err => {
        console.error('Failed to load hidden videos', err);
        setLoading(false);
      });
  };

  const handleWatchVideo = async (videoId: string, title: string) => {
    setWatchTitle(title);
    setIsWatchModalOpen(true);
    setWatchStreamUrl('');
    try {
      const data = await studentApi.getStreamToken(videoId);
      setWatchStreamUrl(data.streamUrl);
    } catch (e) {
      Toast.fire({ icon: 'error', title: 'Failed to load video stream' });
      setIsWatchModalOpen(false);
    }
  };

  const handleExtendValidity = async (video: any) => {
    const result = await ThemedAlert.fire({
      icon: 'question',
      title: 'Re-activate Video?',
      text: `Reset validity for "${video.title}"? It will become visible to students for another ${video.accessDays || 30} days starting from today.`,
      showCancelButton: true,
      confirmButtonText: 'Yes, Re-activate',
      cancelButtonText: 'Cancel',
      customClass: {
        confirmButton: 'bg-blue-600 text-white font-bold px-6 py-2.5 rounded-xl hover:bg-blue-700',
        cancelButton: 'bg-[#333333] text-white font-medium px-6 py-2.5 rounded-xl ml-3 hover:bg-[#444444]',
        popup: 'border border-white/10 rounded-2xl bg-[#161616]',
      },
      buttonsStyling: false,
    });

    if (result.isConfirmed) {
      try {
        await adminApi.extendVideoValidity(video.id);
        Toast.fire({ icon: 'success', title: 'Video re-activated successfully' });
        fetchHiddenVideos();
      } catch (e) {
        Toast.fire({ icon: 'error', title: 'Failed to re-activate video' });
      }
    }
  };

  const handleDeleteVideo = async (id: string) => {
    const result = await ThemedAlert.fire({
      icon: 'warning',
      title: 'Delete Video?',
      text: 'Are you sure you want to permanently delete this video?',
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
        Toast.fire({ icon: 'success', title: 'Video deleted permanently' });
        fetchHiddenVideos();
      } catch (e) {
        Toast.fire({ icon: 'error', title: 'Failed to delete video' });
      }
    }
  };

  // Distinct courses for filter
  const courseOptions = Array.from(new Set(hiddenVideos.map(v => v.programTitle)));

  // Filtered videos
  const filteredVideos = hiddenVideos.filter(v => {
    const matchesSearch = v.title.toLowerCase().includes(searchQuery.toLowerCase()) ||
                          v.programTitle.toLowerCase().includes(searchQuery.toLowerCase()) ||
                          v.moduleTitle.toLowerCase().includes(searchQuery.toLowerCase());
    const matchesCourse = selectedCourseFilter === 'ALL' || v.programTitle === selectedCourseFilter;
    return matchesSearch && matchesCourse;
  });

  return (
    <div className="max-w-7xl mx-auto space-y-8 animate-fade-in-up">
      {/* Header */}
      <div className="flex flex-col sm:flex-row justify-between sm:items-end gap-4">
        <div>
          <div className="flex items-center gap-2 mb-1">
            <span className="p-1.5 bg-rose-50 text-rose-600 rounded-lg">
              <EyeOff className="w-5 h-5" />
            </span>
            <h1 className="text-3xl font-extrabold text-[#111111]">Hidden Videos</h1>
          </div>
          <p className="text-[14px] text-gray-500 font-medium">
            Videos that have passed their course validity duration and are automatically hidden from students.
          </p>
        </div>

        <button
          onClick={fetchHiddenVideos}
          className="flex items-center gap-2 px-5 py-2.5 bg-white border border-gray-200 text-gray-700 font-bold rounded-xl hover:bg-gray-50 transition-colors shadow-sm self-start sm:self-auto text-sm"
        >
          <RotateCcw className="w-4 h-4" /> Refresh
        </button>
      </div>

      {/* Stats Cards */}
      <div className="grid grid-cols-1 sm:grid-cols-3 gap-4">
        <div className="bg-white rounded-2xl p-5 border border-gray-100 shadow-sm flex items-center gap-4">
          <div className="w-12 h-12 rounded-xl bg-rose-50 text-rose-600 flex items-center justify-center shrink-0">
            <EyeOff className="w-6 h-6" />
          </div>
          <div>
            <h4 className="text-2xl font-black text-slate-900">{hiddenVideos.length}</h4>
            <p className="text-xs font-semibold text-slate-400 uppercase tracking-wider">Total Hidden Videos</p>
          </div>
        </div>

        <div className="bg-white rounded-2xl p-5 border border-gray-100 shadow-sm flex items-center gap-4">
          <div className="w-12 h-12 rounded-xl bg-blue-50 text-blue-600 flex items-center justify-center shrink-0">
            <Folder className="w-6 h-6" />
          </div>
          <div>
            <h4 className="text-2xl font-black text-slate-900">{courseOptions.length}</h4>
            <p className="text-xs font-semibold text-slate-400 uppercase tracking-wider">Courses Affected</p>
          </div>
        </div>

        <div className="bg-white rounded-2xl p-5 border border-gray-100 shadow-sm flex items-center gap-4">
          <div className="w-12 h-12 rounded-xl bg-amber-50 text-amber-600 flex items-center justify-center shrink-0">
            <Clock className="w-6 h-6" />
          </div>
          <div>
            <h4 className="text-sm font-bold text-slate-900 leading-snug">Auto-hidden past validity</h4>
            <p className="text-xs font-semibold text-slate-400 mt-0.5">Hidden from student modules</p>
          </div>
        </div>
      </div>

      {/* Filter and Search Bar */}
      <div className="bg-white rounded-2xl p-4 border border-gray-100 shadow-sm flex flex-col sm:flex-row items-center gap-3 justify-between">
        <div className="relative w-full sm:w-80">
          <Search className="absolute left-3.5 top-1/2 -translate-y-1/2 w-4 h-4 text-gray-400" />
          <input
            type="text"
            placeholder="Search by video, course, or folder..."
            value={searchQuery}
            onChange={(e) => setSearchQuery(e.target.value)}
            className="w-full pl-10 pr-4 py-2 bg-slate-50 border border-slate-200/80 rounded-xl text-sm focus:outline-none focus:bg-white focus:border-blue-400 transition-all text-slate-800"
          />
        </div>

        <div className="flex items-center gap-2 w-full sm:w-auto">
          <span className="text-xs font-bold text-slate-500 whitespace-nowrap">Filter Course:</span>
          <select
            value={selectedCourseFilter}
            onChange={(e) => setSelectedCourseFilter(e.target.value)}
            className="bg-slate-50 border border-slate-200/80 text-slate-800 text-xs font-bold py-2 px-3 rounded-xl focus:outline-none focus:border-blue-400"
          >
            <option value="ALL">All Courses ({hiddenVideos.length})</option>
            {courseOptions.map(c => (
              <option key={c} value={c}>{c}</option>
            ))}
          </select>
        </div>
      </div>

      {/* Videos List */}
      {loading ? (
        <div className="py-16 text-center">
          <div className="animate-spin rounded-full h-8 w-8 border-b-2 border-blue-600 mx-auto"></div>
          <p className="text-xs font-semibold text-slate-400 mt-3">Loading hidden videos...</p>
        </div>
      ) : filteredVideos.length === 0 ? (
        <div className="bg-white rounded-3xl p-12 text-center border border-gray-100 shadow-sm flex flex-col items-center">
          <div className="w-16 h-16 rounded-2xl bg-emerald-50 text-emerald-600 flex items-center justify-center mb-4">
            <Sparkles className="w-8 h-8" />
          </div>
          <h3 className="text-lg font-black text-slate-900">No Hidden Videos</h3>
          <p className="text-sm font-medium text-slate-500 max-w-md mt-1">
            {searchQuery || selectedCourseFilter !== 'ALL' 
              ? 'No hidden videos match your current search or filter criteria.' 
              : 'All published videos are currently active within their course validity duration.'}
          </p>
        </div>
      ) : (
        <div className="space-y-3">
          {filteredVideos.map(video => (
            <div
              key={video.id}
              className="bg-white rounded-2xl p-4 sm:p-5 border border-rose-100/70 shadow-sm hover:shadow-md transition-all flex flex-col sm:flex-row sm:items-center justify-between gap-4"
            >
              {/* Left Info */}
              <div className="flex items-start gap-4 flex-1 min-w-0">
                <div 
                  onClick={() => handleWatchVideo(video.id, video.title)}
                  className="w-12 h-12 rounded-xl bg-slate-900 text-white flex items-center justify-center shrink-0 cursor-pointer group hover:bg-blue-600 transition-colors shadow-sm"
                  title="Click to preview video"
                >
                  <PlayCircle className="w-6 h-6 text-white/90 group-hover:scale-110 transition-transform" />
                </div>

                <div className="min-w-0 flex-1">
                  <div className="flex flex-wrap items-center gap-2 mb-1">
                    <h3 className="text-base font-black text-slate-900 truncate">
                      {video.title}
                    </h3>
                    <span className="px-2.5 py-0.5 rounded-full text-[10px] font-black uppercase tracking-wider bg-rose-50 text-rose-600 border border-rose-200/60">
                      Hidden from students
                    </span>
                    {video.daysPast > 0 && (
                      <span className="px-2 py-0.5 rounded-full text-[10px] font-bold bg-slate-100 text-slate-600">
                        Expired {video.daysPast} {video.daysPast === 1 ? 'day' : 'days'} ago
                      </span>
                    )}
                  </div>

                  <div className="flex flex-wrap items-center gap-x-4 gap-y-1 text-xs text-slate-500 font-medium">
                    <span className="flex items-center gap-1 text-slate-700 font-bold">
                      <Folder className="w-3.5 h-3.5 text-blue-500" />
                      {video.programTitle} ({video.accessDays} Days Validity)
                    </span>
                    <span className="text-slate-300">•</span>
                    <span className="flex items-center gap-1 text-slate-600">
                      <Layers className="w-3.5 h-3.5 text-slate-400" />
                      Folder: {video.moduleTitle}
                    </span>
                    <span className="text-slate-300">•</span>
                    <span className="flex items-center gap-1 text-slate-400">
                      <Calendar className="w-3.5 h-3.5" />
                      Scheduled: {new Date(video.scheduledDate || video.expiryDate).toLocaleDateString()}
                    </span>
                  </div>
                </div>
              </div>

              {/* Action Buttons */}
              <div className="flex items-center gap-2 shrink-0 self-end sm:self-center">
                <button
                  onClick={() => handleWatchVideo(video.id, video.title)}
                  className="px-3.5 py-2 bg-slate-50 hover:bg-slate-100 text-slate-700 text-xs font-bold rounded-xl border border-slate-200 transition-colors flex items-center gap-1.5"
                  title="Preview Video"
                >
                  <PlayCircle className="w-4 h-4 text-blue-600" /> Preview
                </button>

                <button
                  onClick={() => handleExtendValidity(video)}
                  className="px-3.5 py-2 bg-blue-50 hover:bg-blue-100 text-blue-700 text-xs font-bold rounded-xl border border-blue-200 transition-colors flex items-center gap-1.5"
                  title="Re-activate / Reset Validity Duration"
                >
                  <RotateCcw className="w-4 h-4 text-blue-600" /> Re-activate
                </button>

                <button
                  onClick={() => handleDeleteVideo(video.id)}
                  className="p-2 text-slate-300 hover:text-red-500 rounded-lg hover:bg-red-50 transition-colors"
                  title="Delete Video"
                >
                  <Trash2 className="w-4 h-4" />
                </button>
              </div>
            </div>
          ))}
        </div>
      )}

      {/* Video Watch Preview Modal */}
      <Modal isOpen={isWatchModalOpen} onClose={() => { setIsWatchModalOpen(false); setWatchStreamUrl(''); }} title={watchTitle || 'Video Preview'}>
        <div className="aspect-video bg-black rounded-xl overflow-hidden shadow-2xl relative flex items-center justify-center">
          {watchStreamUrl ? (
            watchStreamUrl.includes('iframe.mediadelivery.net') ? (
              <iframe
                src={watchStreamUrl}
                loading="lazy"
                className="w-full h-full border-0 absolute inset-0"
                allow="accelerometer;gyroscope;autoplay;encrypted-media;picture-in-picture;"
                allowFullScreen={true}
              />
            ) : (
              <Player
                url={watchStreamUrl}
                controls={true}
                playing={true}
                width="100%"
                height="100%"
              />
            )
          ) : (
            <div className="text-white flex items-center gap-2 text-sm font-semibold">
              <div className="animate-spin rounded-full h-5 w-5 border-b-2 border-white"></div>
              Loading stream...
            </div>
          )}
        </div>
      </Modal>
    </div>
  );
}
