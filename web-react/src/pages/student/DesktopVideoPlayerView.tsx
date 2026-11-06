import React, { useEffect, useState } from 'react';
import { useParams, Link, useNavigate } from 'react-router-dom';
import { studentApi } from '../../services/api';
import { ArrowLeft, Lock, AlertCircle, PlayCircle, CheckCircle2, Circle, ChevronDown, ChevronRight, FileText, CheckCircle } from 'lucide-react';
import ReactPlayer from 'react-player';
const Player = ReactPlayer as any;

export default function DesktopVideoPlayerView() {
  const { videoId: id } = useParams();
  const navigate = useNavigate();
  const [streamInfo, setStreamInfo] = useState<any>(null);
  const [courseData, setCourseData] = useState<any>(null);
  const [error, setError] = useState<string | null>(null);
  const [loading, setLoading] = useState(true);
  const [isCompleting, setIsCompleting] = useState(false);
  
  const [expandedModules, setExpandedModules] = useState<Record<string, boolean>>({});

  useEffect(() => {
    if (id) {
      setLoading(true);
      studentApi.getStreamToken(id)
        .then(data => {
          setStreamInfo(data);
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
      } catch (e) {}
    };
    window.addEventListener('message', handleMessage);
    return () => window.removeEventListener('message', handleMessage);
  }, [id, currentVideoCompleted, isCompleting]);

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

  if (loading) {
    return (
      <div className="min-h-screen bg-[#0B1120] flex items-center justify-center">
        <div className="animate-spin rounded-full h-12 w-12 border-b-2 border-[#E2F835]"></div>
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
            <Link to="/student/dashboard" className="block w-full py-3.5 bg-blue-600 hover:bg-blue-700 text-white font-bold rounded-xl shadow-md transition-all text-sm">
              Upgrade Now
            </Link>
            <button onClick={() => navigate(-1)} className="block w-full py-3.5 bg-gray-50 hover:bg-gray-100 text-gray-600 font-bold rounded-xl transition-all text-sm">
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
          <button onClick={() => navigate(-1)} className="mt-6 px-6 py-2.5 bg-gray-800 hover:bg-gray-700 text-white font-medium rounded-lg transition-all">
            Go Back
          </button>
        </div>
      </div>
    );
  }

  const renderVideoPlayer = () => {
    if (streamInfo.type === 'YOUTUBE') {
      return (
        <div className="w-full h-full bg-black rounded-2xl overflow-hidden shadow-2xl">
          <Player
            url={streamInfo.streamUrl}
            width="100%"
            height="100%"
            controls={true}
            onEnded={handleMarkComplete}
            config={{ youtube: { playerVars: { showinfo: 0, rel: 0, modestbranding: 1 } } }}
          />
        </div>
      );
    }
    return (
      <div className="w-full h-full bg-black rounded-2xl overflow-hidden shadow-2xl relative group">
        <iframe
          src={streamInfo.streamUrl}
          style={{ border: 'none', position: 'absolute', top: 0, left: 0, height: '100%', width: '100%' }}
          allow="accelerometer; gyroscope; autoplay; encrypted-media; picture-in-picture;"
          allowFullScreen={true}
        />
        <div className="absolute inset-0 pointer-events-none rounded-2xl shadow-[inset_0_0_100px_rgba(0,0,0,0.5)]"></div>
      </div>
    );
  };

  return (
    <div className="flex h-screen bg-[#060A14] font-sans overflow-hidden text-gray-300">
      
      {/* Main Content Area (Video + Details) */}
      <div className="flex-1 flex flex-col h-full overflow-y-auto custom-scrollbar-dark relative z-10">
        
        {/* Sleek Dark Header */}
        <div className="h-20 bg-[#0A0F1D]/80 backdrop-blur-md flex items-center px-10 border-b border-white/5 sticky top-0 z-50">
          <button 
            onClick={() => navigate('/student/dashboard')}
            className="flex items-center gap-3 text-gray-400 hover:text-white transition-all text-sm font-bold bg-white/5 hover:bg-white/10 px-4 py-2 rounded-xl"
          >
            <ArrowLeft size={16} /> Back to Dashboard
          </button>
          <div className="mx-auto flex items-center gap-3 text-sm font-medium">
            <span className="text-gray-500 hidden md:block">{streamInfo.videoDetails?.courseTitle}</span>
            <ChevronRight className="w-4 h-4 text-gray-700 hidden md:block" />
            <span className="text-white bg-white/5 px-4 py-1.5 rounded-full font-semibold drop-shadow-sm border border-white/10">
              {streamInfo.videoDetails?.moduleTitle}
            </span>
          </div>
          <div className="w-32"></div> {/* Spacer */}
        </div>

        {/* Video Player Section */}
        <div className="w-full max-w-7xl mx-auto px-6 lg:px-10 py-8">
          <div className="relative pt-[56.25%] w-full rounded-2xl ring-1 ring-white/10 shadow-[0_0_50px_rgba(0,0,0,0.8)]">
            <div className="absolute inset-0">
              {renderVideoPlayer()}
            </div>
          </div>
          
          {/* Video Metadata / Controls */}
          <div className="mt-8 flex flex-col xl:flex-row justify-between items-start gap-6 bg-[#0A0F1D] p-8 rounded-3xl border border-white/5 shadow-xl">
            <div className="flex-1">
              <div className="flex items-center gap-3 mb-3">
                <span className="px-3 py-1 bg-brand-primary/10 text-brand-primary text-[11px] font-black uppercase tracking-widest rounded-lg border border-brand-primary/20">
                  Current Lesson
                </span>
                <span className="text-sm font-bold text-gray-500">Video Lesson</span>
              </div>
              <h1 className="text-3xl lg:text-4xl font-black text-white tracking-tight leading-tight">
                {streamInfo.videoDetails?.title}
              </h1>
            </div>
            
            <button 
              onClick={handleMarkComplete}
              disabled={currentVideoCompleted || isCompleting}
              className={`shrink-0 flex items-center justify-center gap-3 px-8 py-4 rounded-xl font-bold text-[15px] transition-all duration-300 ${
                currentVideoCompleted 
                  ? 'bg-green-500/10 text-green-400 border border-green-500/20 cursor-default' 
                  : 'bg-brand-primary text-brand-darkest hover:bg-[#cbe32d] hover:shadow-[0_0_20px_rgba(226,248,53,0.3)] hover:-translate-y-0.5'
              }`}
            >
              {currentVideoCompleted ? (
                <>
                  <CheckCircle size={22} className="text-green-400" />
                  Lesson Completed
                </>
              ) : (
                <>
                  {isCompleting ? <div className="animate-spin rounded-full h-5 w-5 border-b-2 border-brand-darkest"></div> : <CheckCircle2 size={22} />}
                  Mark as Complete
                </>
              )}
            </button>
          </div>

          {/* Details section */}
          <div className="mt-6 bg-[#0A0F1D] rounded-3xl border border-white/5 p-8 mb-20 shadow-xl">
            <h3 className="text-xl font-bold text-white mb-6">Overview</h3>
            <div className="prose prose-invert max-w-none">
              <p className="leading-relaxed text-[16px] text-gray-400">
                Welcome to this lesson on <strong className="text-white">{streamInfo.videoDetails?.title}</strong>. 
                Make sure to watch the entire video carefully. If you have any questions, please reach out to your instructor.
              </p>
            </div>
          </div>
        </div>
      </div>

      {/* Modern Right Sidebar (Curriculum) */}
      <div className="w-96 bg-[#0A0F1D] border-l border-white/5 flex flex-col shadow-[-10px_0_30px_rgba(0,0,0,0.5)] z-40 relative">
        <div className="h-20 flex items-center justify-between px-8 border-b border-white/5 shrink-0 bg-[#0A0F1D]/80 backdrop-blur-md">
          <h2 className="font-black text-lg text-white">Course Content</h2>
        </div>

        <div className="flex-1 overflow-y-auto custom-scrollbar-dark p-4">
          {!courseData ? (
             <div className="p-8 text-center">
               <div className="animate-spin rounded-full h-8 w-8 border-b-2 border-[#E2F835] mx-auto mb-4"></div>
               <p className="text-gray-500 font-medium text-sm">Loading curriculum...</p>
             </div>
          ) : courseData.modules?.length === 0 ? (
             <div className="p-8 text-center text-gray-500 text-sm bg-white/5 rounded-2xl border border-white/10">No modules found.</div>
          ) : (
            <div className="space-y-3">
              {courseData.modules.map((module: any) => {
                const isExpanded = expandedModules[module.id];
                const totalVids = module.videos?.length || 0;
                const completedVids = module.videos?.filter((v:any) => v.isCompleted).length || 0;
                const progress = totalVids > 0 ? (completedVids / totalVids) * 100 : 0;
                
                return (
                  <div key={module.id} className="bg-white/5 border border-white/10 rounded-2xl overflow-hidden transition-all duration-300">
                    <div 
                      className={`p-5 cursor-pointer transition-colors ${isExpanded ? 'bg-white/[0.08]' : 'hover:bg-white/[0.08]'}`}
                      onClick={() => toggleModule(module.id)}
                    >
                      <div className="flex items-start justify-between">
                        <div className="pr-4 flex-1">
                          <h3 className="font-bold text-[15px] text-white leading-tight mb-2">{module.title}</h3>
                          <div className="flex items-center gap-3">
                            <span className="text-[11px] text-gray-400 font-bold tracking-wider uppercase">
                              {completedVids}/{totalVids} Completed
                            </span>
                          </div>
                          {/* Mini progress bar */}
                          <div className="h-1 bg-white/10 rounded-full mt-3 overflow-hidden">
                            <div className="h-full bg-brand-primary rounded-full transition-all duration-1000" style={{ width: `${progress}%` }}></div>
                          </div>
                        </div>
                        <div className={`shrink-0 w-8 h-8 rounded-full flex items-center justify-center transition-all ${isExpanded ? 'bg-white/10 text-white' : 'text-gray-500'}`}>
                          {isExpanded ? <ChevronDown size={18} /> : <ChevronRight size={18} />}
                        </div>
                      </div>
                    </div>
                    
                    {isExpanded && module.videos?.length > 0 && (
                      <div className="bg-[#060A14]/50 p-2">
                        {module.videos.map((video: any, index: number) => {
                          const isCurrent = video.id === id;
                          return (
                            <Link 
                              key={video.id}
                              to={video.isAccessible ? `/student/video/${video.id}` : '#'}
                              className={`flex items-start gap-4 p-3 rounded-xl transition-all duration-200 my-1 ${
                                isCurrent 
                                  ? 'bg-brand-primary/10 border border-brand-primary/20' 
                                  : 'hover:bg-white/5 border border-transparent'
                              } ${!video.isAccessible ? 'opacity-40 cursor-not-allowed' : ''}`}
                            >
                              <div className="mt-0.5 shrink-0 relative">
                                {video.isAccessible ? (
                                  video.isCompleted ? (
                                    <CheckCircle2 size={18} className="text-[#E2F835]" />
                                  ) : isCurrent ? (
                                    <div className="relative">
                                      <PlayCircle size={18} className="text-[#E2F835]" />
                                      <div className="absolute inset-0 bg-[#E2F835] rounded-full blur animate-ping opacity-30"></div>
                                    </div>
                                  ) : (
                                    <Circle size={18} className="text-gray-600 group-hover:text-gray-400" />
                                  )
                                ) : (
                                  <Lock size={18} className="text-gray-600" />
                                )}
                              </div>
                              <div className="flex-1">
                                <p className={`text-[13px] leading-snug mb-1 ${isCurrent ? 'font-black text-[#E2F835]' : 'font-semibold text-gray-300'}`}>
                                  {index + 1}. {video.title}
                                </p>
                                {video.duration && (
                                  <p className="text-[11px] text-gray-500 font-bold tracking-wider">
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
