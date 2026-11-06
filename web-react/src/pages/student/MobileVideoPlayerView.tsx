import React, { useEffect, useState } from 'react';
import { useParams, Link, useNavigate } from 'react-router-dom';
import { studentApi } from '../../services/api';
import { ArrowLeft, Lock, AlertCircle, PlayCircle, CheckCircle2, Circle, Menu, X, ChevronDown, ChevronRight, FileText } from 'lucide-react';
import ReactPlayer from 'react-player';
const Player = ReactPlayer as any;

export default function MobileVideoPlayerView() {
  const { videoId: id } = useParams();
  const navigate = useNavigate();
  const [streamInfo, setStreamInfo] = useState<any>(null);
  const [courseData, setCourseData] = useState<any>(null);
  const [error, setError] = useState<string | null>(null);
  const [loading, setLoading] = useState(true);
  const [isCompleting, setIsCompleting] = useState(false);
  
  const [sidebarOpen, setSidebarOpen] = useState(false);
  const [expandedModules, setExpandedModules] = useState<Record<string, boolean>>({});

  useEffect(() => {
    if (id) {
      setLoading(true);
      studentApi.getStreamToken(id)
        .then(data => {
          setStreamInfo(data);
          // Fetch full curriculum if we have the programId
          if (data.videoDetails?.programId) {
            localStorage.setItem(`last_played_video_${data.videoDetails.programId}`, id);
            localStorage.setItem('last_played_video_global', id);
            return studentApi.getProgramTimeline(data.videoDetails.programId);
          } else {
            localStorage.setItem('last_played_video_global', id);
          }
          return null;
        })
        .then(timeline => {
          if (timeline) {
            setCourseData(timeline);
            // Auto expand the module containing this video
            const newExpanded: Record<string, boolean> = {};
            timeline.modules?.forEach((m: any) => {
              if (m.videos?.some((v: any) => v.id === id)) {
                newExpanded[m.id] = true;
              }
            });
            setExpandedModules(newExpanded);
          }
          setLoading(false);
        })
        .catch(err => {
          if (err.response?.data?.upgradeRequired) {
            setError('PREMIUM_REQUIRED');
          } else {
            setError(err.response?.data?.error || 'Failed to load video');
          }
          setLoading(false);
        });
    }
  }, [id]);

  useEffect(() => {
    const preventContextMenu = (e: MouseEvent) => e.preventDefault();
    const preventShortcuts = (e: KeyboardEvent) => {
      if (
        e.key === 'F12' || 
        (e.ctrlKey && e.shiftKey && (e.key === 'I' || e.key === 'J' || e.key === 'i' || e.key === 'j')) ||
        (e.ctrlKey && (e.key === 'U' || e.key === 'u'))
      ) {
        e.preventDefault();
      }
    };

    document.addEventListener('contextmenu', preventContextMenu);
    document.addEventListener('keydown', preventShortcuts);

    return () => {
      document.removeEventListener('contextmenu', preventContextMenu);
      document.removeEventListener('keydown', preventShortcuts);
    };
  }, []);

  const toggleModule = (moduleId: string) => {
    setExpandedModules(prev => ({ ...prev, [moduleId]: !prev[moduleId] }));
  };

  const currentVideoCompleted = (() => {
    if (!courseData || !id) return false;
    for (const m of courseData.modules) {
      const v = m.videos?.find((v:any) => v.id === id);
      if (v) return v.isCompleted;
    }
    return false;
  })();

  const handleMarkComplete = async () => {
    if (!id || currentVideoCompleted) return;
    setIsCompleting(true);
    try {
      await studentApi.markVideoCompleted(id, true);
      // update local state
      setCourseData((prev: any) => {
        if (!prev) return prev;
        const newModules = prev.modules.map((m: any) => ({
          ...m,
          videos: m.videos?.map((v: any) => v.id === id ? { ...v, isCompleted: true } : v)
        }));
        return { ...prev, modules: newModules };
      });
    } catch (error) {
      console.error('Failed to mark complete', error);
    }
    setIsCompleting(false);
  };

  useEffect(() => {
    const handleMessage = (event: MessageEvent) => {
      try {
        const data = typeof event.data === 'string' ? JSON.parse(event.data) : event.data;
        if (data && (data.event === 'ended' || data.type === 'ended')) {
          handleMarkComplete();
        }
      } catch (e) {
        // Ignore non-JSON messages
      }
    };
    window.addEventListener('message', handleMessage);
    return () => window.removeEventListener('message', handleMessage);
  }, [id, currentVideoCompleted, isCompleting]);

  if (loading) {
    return (
      <div className="min-h-screen bg-[#0B1120] flex items-center justify-center">
        <div className="animate-spin rounded-full h-12 w-12 border-b-2 border-blue-500"></div>
      </div>
    );
  }

  if (error === 'PREMIUM_REQUIRED') {
    return (
      <div className="min-h-screen bg-[#F8FAFC] flex items-center justify-center p-6">
        <div className="max-w-md w-full bg-white rounded-3xl p-10 text-center shadow-2xl shadow-blue-900/5 border border-blue-100 relative overflow-hidden">
          <div className="absolute top-0 left-0 w-full h-1.5 bg-gradient-to-r from-blue-500 to-indigo-600"></div>
          <div className="w-20 h-20 bg-blue-50 rounded-full flex items-center justify-center mx-auto mb-6">
            <Lock className="w-10 h-10 text-blue-600" />
          </div>
          <h2 className="text-2xl font-black text-gray-900 mb-3">Premium Content</h2>
          <p className="text-gray-500 mb-8 font-medium leading-relaxed">
            This lesson is locked. You need an active subscription to access this material.
          </p>
          <div className="space-y-3">
            <Link 
              to="/student/dashboard" 
              className="block w-full py-3.5 bg-blue-600 hover:bg-blue-700 text-white font-bold rounded-xl shadow-md transition-all text-sm"
            >
              Upgrade Now
            </Link>
            <button 
              onClick={() => navigate(-1)} 
              className="block w-full py-3.5 bg-gray-50 hover:bg-gray-100 text-gray-600 font-bold rounded-xl transition-all text-sm"
            >
              Go Back
            </button>
          </div>
        </div>
      </div>
    );
  }

  if (error || !streamInfo) {
    return (
      <div className="min-h-screen bg-[#0B1120] flex items-center justify-center p-6">
        <div className="max-w-md w-full bg-gray-900 rounded-2xl p-8 border border-gray-800 text-center">
          <AlertCircle className="w-12 h-12 text-red-500 mx-auto mb-4" />
          <h2 className="text-xl font-bold text-white mb-2">Error</h2>
          <p className="text-gray-400">{error || 'Video could not be loaded'}</p>
          <button 
            onClick={() => navigate(-1)} 
            className="mt-6 px-6 py-2.5 bg-gray-800 hover:bg-gray-700 text-white font-medium rounded-lg transition-all"
          >
            Go Back
          </button>
        </div>
      </div>
    );
  }


  const renderVideoPlayer = () => {
    if (streamInfo.type === 'YOUTUBE') {
      return (
        <div className="w-full h-full bg-black">
          <Player
            url={streamInfo.streamUrl}
            width="100%"
            height="100%"
            controls={true}
            onEnded={handleMarkComplete}
            config={{
              youtube: { playerVars: { showinfo: 0, rel: 0, modestbranding: 1 } }
            }}
          />
        </div>
      );
    }
    return (
      <div className="w-full h-full bg-black relative">
        <iframe
          src={streamInfo.streamUrl}
          style={{ border: 'none', position: 'absolute', top: 0, left: 0, height: '100%', width: '100%' }}
          allow="accelerometer; gyroscope; autoplay; encrypted-media; picture-in-picture;"
          allowFullScreen={true}
        />
      </div>
    );
  };

  return (
    <div className="flex flex-col lg:flex-row h-screen bg-white font-sans overflow-hidden">
      
      {/* Mobile Header (Visible only on small screens) */}
      <div className="lg:hidden h-14 bg-[#0B1120] w-full flex items-center justify-between px-4 border-b border-gray-800 flex-shrink-0 z-40">
        <button 
          onClick={() => navigate(-1)} 
          className="w-8 h-8 flex items-center justify-center text-white hover:bg-white/10 rounded-full transition-colors"
        >
          <ArrowLeft size={20} />
        </button>
        <div className="flex-1 min-w-0 px-3 text-center">
          <p className="text-white font-bold text-sm truncate">
            {streamInfo.videoDetails?.moduleTitle || 'Video Player'}
          </p>
        </div>
        <button 
          onClick={() => setSidebarOpen(true)} 
          className="w-8 h-8 flex items-center justify-center text-white hover:bg-white/10 rounded-full transition-colors"
        >
          <Menu size={20} />
        </button>
      </div>

      {/* Main Content Area (Video + Details) */}
      <div className="flex-1 flex flex-col h-full overflow-y-auto">
        
        {/* Dark Video Header (Desktop) */}
        <div className="hidden lg:flex h-16 bg-[#0B1120] items-center px-6 border-b border-gray-800 flex-shrink-0">
          <button 
            onClick={() => navigate('/student/dashboard')}
            className="flex items-center gap-2 text-gray-400 hover:text-white transition-colors text-sm font-bold"
          >
            <ArrowLeft size={16} /> Back to Dashboard
          </button>
          <div className="mx-auto text-gray-400 text-sm font-medium">
            {streamInfo.videoDetails?.courseTitle} <span className="mx-2 text-gray-600">/</span> <span className="text-white">{streamInfo.videoDetails?.moduleTitle}</span>
          </div>
          <div className="w-24"></div> {/* Spacer for centering */}
        </div>

        {/* Video Player Container */}
        <div className="w-full bg-[#0B1120] relative">
          <div className="max-w-6xl mx-auto">
            <div className="relative pt-[56.25%]"> {/* 16:9 Aspect Ratio */}
              <div className="absolute inset-0">
                {renderVideoPlayer()}
              </div>
            </div>
          </div>
        </div>

        {/* Below Video Content */}
        <div className="flex-1 bg-white">
          <div className="max-w-6xl mx-auto px-6 py-8">
            
            <div className="flex flex-col sm:flex-row justify-between sm:items-start gap-4 mb-6">
              <h1 className="text-2xl md:text-3xl font-black text-gray-900">
                {streamInfo.videoDetails?.title}
              </h1>
              <button 
                onClick={handleMarkComplete}
                disabled={currentVideoCompleted || isCompleting}
                className={`shrink-0 flex items-center justify-center gap-2 px-4 py-2.5 rounded-lg font-bold text-sm transition-colors ${
                  currentVideoCompleted 
                    ? 'bg-green-100 text-green-700 cursor-default' 
                    : 'bg-blue-600 text-white hover:bg-blue-700 shadow-sm hover:shadow-md'
                }`}
              >
                <CheckCircle2 size={18} />
                {currentVideoCompleted ? 'Completed' : (isCompleting ? 'Marking...' : 'Mark as Complete')}
              </button>
            </div>
            
            {/* Tabs */}
            {/* Details section */}
            <div className="mt-8">
              <h3 className="text-lg font-bold text-gray-900 mb-4">Overview</h3>
              <div className="prose max-w-none text-gray-600">
                <p className="leading-relaxed text-[15px]">
                  Welcome to this lesson on <strong>{streamInfo.videoDetails?.title}</strong>. 
                  Make sure to watch the entire video carefully. If you have any questions, please reach out to your instructor.
                </p>
              </div>
            </div>

          </div>
        </div>
      </div>

      {/* Right Sidebar (Curriculum) */}
      <div className={`fixed inset-y-0 right-0 w-80 bg-white border-l border-gray-200 z-50 transform transition-transform duration-300 lg:relative lg:translate-x-0 flex flex-col ${sidebarOpen ? 'translate-x-0' : 'translate-x-full'}`}>
        
        <div className="h-16 flex items-center justify-between px-6 border-b border-gray-100 shrink-0">
          <h2 className="font-bold text-gray-900">Course Content</h2>
          <button onClick={() => setSidebarOpen(false)} className="lg:hidden text-gray-400 hover:text-gray-700">
            <X size={20} />
          </button>
        </div>

        <div className="flex-1 overflow-y-auto custom-scrollbar">
          {!courseData ? (
             <div className="p-6 text-center text-gray-400 text-sm">Loading curriculum...</div>
          ) : courseData.modules?.length === 0 ? (
             <div className="p-6 text-center text-gray-400 text-sm">No modules found.</div>
          ) : (
            <div className="divide-y divide-gray-100">
              {courseData.modules.map((module: any) => {
                const isExpanded = expandedModules[module.id];
                const totalVids = module.videos?.length || 0;
                const completedVids = module.videos?.filter((v:any) => v.isCompleted).length || 0;
                
                return (
                  <div key={module.id} className="bg-white">
                    <div 
                      className="p-4 hover:bg-gray-50 cursor-pointer transition-colors"
                      onClick={() => toggleModule(module.id)}
                    >
                      <div className="flex items-start justify-between">
                        <div className="pr-4">
                          <h3 className="font-bold text-[14px] text-gray-900 leading-tight mb-1">{module.title}</h3>
                          <p className="text-[11px] text-gray-500 font-medium">
                            {completedVids} / {totalVids} | {module.totalDuration || '0m'}
                          </p>
                        </div>
                        <div className="text-gray-400 shrink-0 mt-0.5">
                          {isExpanded ? <ChevronDown size={16} /> : <ChevronRight size={16} />}
                        </div>
                      </div>
                    </div>
                    
                    {isExpanded && module.videos?.length > 0 && (
                      <div className="bg-gray-50/50 pb-2">
                        {module.videos.map((video: any, index: number) => {
                          const isCurrent = video.id === id;
                          return (
                            <Link 
                              key={video.id}
                              to={video.isAccessible ? `/student/video/${video.id}` : '#'}
                              className={`flex items-start gap-3 py-3 px-4 transition-colors ${
                                isCurrent 
                                  ? 'bg-blue-50 border-l-2 border-blue-600' 
                                  : 'hover:bg-gray-100 border-l-2 border-transparent'
                              } ${!video.isAccessible ? 'opacity-50 cursor-not-allowed' : ''}`}
                            >
                              <div className="mt-0.5 shrink-0">
                                {video.isAccessible ? (
                                  video.isCompleted ? (
                                    <CheckCircle2 size={14} className="text-green-500" />
                                  ) : isCurrent ? (
                                    <PlayCircle size={14} className="text-blue-600" />
                                  ) : (
                                    <Circle size={14} className="text-gray-300" />
                                  )
                                ) : (
                                  <Lock size={14} className="text-gray-400" />
                                )}
                              </div>
                              <div className="flex-1">
                                <p className={`text-[13px] leading-tight mb-1 ${isCurrent ? 'font-bold text-blue-900' : 'font-medium text-gray-700'}`}>
                                  {index + 1}. {video.title}
                                </p>
                                {video.duration && (
                                  <p className="text-[11px] text-gray-500 font-medium flex items-center gap-1.5">
                                    {video.duration}
                                  </p>
                                )}
                              </div>
                            </Link>
                          );
                        })}
                      </div>
                    )}
                  </div>
                );
              })}
            </div>
          )}
        </div>
      </div>

    </div>
  );
}
