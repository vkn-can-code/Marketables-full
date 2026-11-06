import React, { useEffect, useState } from 'react';
import { useParams, useNavigate } from 'react-router-dom';
import { studentApi } from '../../services/api';
import { 
  Calendar, 
  Lock, 
  CheckCircle2, 
  PlayCircle, 
  BookOpen, 
  Clock, 
  ChevronDown, 
  ChevronRight,
  Folder,
  Play,
  Circle
} from 'lucide-react';

export default function MobileCourseView() {
  const { id } = useParams();
  const navigate = useNavigate();
  const [courseData, setCourseData] = useState<any>(null);
  const [programs, setPrograms] = useState<any[]>([]);
  const [loading, setLoading] = useState(true);
  const [showProgramSelector, setShowProgramSelector] = useState(false);
  const [expandedModules, setExpandedModules] = useState<{ [key: string]: boolean }>({});

  useEffect(() => {
    if (!id) {
      studentApi.getPrograms().then(progs => {
        setPrograms(progs);
        if (progs.length > 0) {
          const firstUnlocked = progs.find((p: any) => !p.isLocked) || progs[0];
          navigate(`/student/program/${firstUnlocked.id}`, { replace: true });
        } else {
          setLoading(false);
        }
      });
      return;
    }

    setLoading(true);
    Promise.all([
      studentApi.getProgramTimeline(id),
      studentApi.getPrograms()
    ])
      .then(([timelineData, programsData]) => {
        setCourseData(timelineData);
        setPrograms(programsData);
        // By default expand the first module
        if (timelineData?.modules && timelineData.modules.length > 0) {
          setExpandedModules({ [timelineData.modules[0].id]: true });
        }
        setLoading(false);
      })
      .catch(err => {
        console.error(err);
        setLoading(false);
      });
  }, [id, navigate]);

  if (loading) {
    return (
      <div className="p-8 flex justify-center items-center min-h-[60vh]">
        <div className="animate-spin rounded-full h-8 w-8 border-b-2 border-blue-600"></div>
      </div>
    );
  }

  if (programs.length === 0) {
    return <div className="p-8 text-center text-gray-400">No courses available.</div>;
  }

  const activeProgram = programs.find(p => p.id === id) || courseData?.program || programs[0];

  const toggleModule = (moduleId: string) => {
    setExpandedModules(prev => ({
      ...prev,
      [moduleId]: !prev[moduleId]
    }));
  };

  const handleResumeCourse = () => {
    if (!courseData?.modules || courseData.modules.length === 0) return;

    // Helper to collect all videos in curriculum order
    const allVideos: any[] = [];
    const extractVideos = (mods: any[]) => {
      mods.forEach((m: any) => {
        if (m.videos && m.videos.length > 0) {
          allVideos.push(...m.videos);
        }
        if (m.children && m.children.length > 0) {
          extractVideos(m.children);
        }
      });
    };
    extractVideos(courseData.modules);

    if (allVideos.length === 0) return;

    const accessibleVideos = allVideos.filter((v: any) => v.isAccessible !== false);
    const candidateList = accessibleVideos.length > 0 ? accessibleVideos : allVideos;

    // 1. Check if there is a last played video saved in localStorage for this program
    const savedVideoId = localStorage.getItem(`last_played_video_${id}`) || localStorage.getItem('last_played_video_global');
    if (savedVideoId) {
      const savedVideo = candidateList.find((v: any) => v.id === savedVideoId);
      if (savedVideo) {
        navigate(`/student/video/${savedVideo.id}`);
        return;
      }
    }

    // 2. Find video currently in progress (watchPercent > 0 and not completed)
    const inProgressVideo = candidateList.find((v: any) => (v.watchPercent > 0 && !v.isCompleted));
    if (inProgressVideo) {
      navigate(`/student/video/${inProgressVideo.id}`);
      return;
    }

    // 3. Find the first uncompleted video
    const nextUncompletedVideo = candidateList.find((v: any) => !v.isCompleted);
    if (nextUncompletedVideo) {
      navigate(`/student/video/${nextUncompletedVideo.id}`);
      return;
    }

    // 4. Fallback: First video in candidate list
    navigate(`/student/video/${candidateList[0].id}`);
  };

  const modules = courseData?.modules || [];
  const totalLectures = modules.length;

  return (
    <div className="bg-[#F8FAFC] min-h-screen font-sans pb-28 text-slate-800">
      
      {/* Dark Navy Hero Header Container - Matches Screenshot 2 */}
      <div className="bg-[#060B1E] bg-gradient-to-b from-[#050816] to-[#0A122E] text-white pt-6 pb-9 px-4 rounded-b-[2.5rem] shadow-xl text-center relative z-20">
        
        {/* Month Selector Dropdown Pill */}
        <div className="relative inline-block mb-3">
          <button 
            onClick={() => setShowProgramSelector(!showProgramSelector)}
            className="inline-flex items-center gap-2 bg-white/10 hover:bg-white/15 border border-white/10 text-white text-xs font-black uppercase tracking-widest px-4 py-1.5 rounded-full cursor-pointer transition-colors shadow-sm"
          >
            <span>{activeProgram?.monthName || 'SEPTEMBER'} {activeProgram?.year || '2026'}</span>
            <ChevronDown className="w-3.5 h-3.5 text-white/80" />
          </button>

          {showProgramSelector && (
            <div className="absolute top-full left-1/2 -translate-x-1/2 mt-2 w-64 bg-white rounded-2xl shadow-2xl border border-slate-100 overflow-hidden z-50 animate-in fade-in zoom-in-95 p-2 text-left text-slate-800">
              <div className="space-y-1">
                {programs.map(p => (
                  <div 
                    key={p.id}
                    onClick={() => {
                      setShowProgramSelector(false);
                      navigate(`/student/program/${p.id}`);
                    }}
                    className={`flex items-center gap-3 p-3 rounded-xl cursor-pointer text-xs font-bold transition-all ${p.id === id ? 'bg-blue-600 text-white shadow-md' : 'text-slate-700 hover:bg-slate-50'}`}
                  >
                    {p.isLocked ? (
                      <Lock className={`w-3.5 h-3.5 ${p.id === id ? 'text-blue-200' : 'text-slate-400'}`} />
                    ) : (
                      <Calendar className={`w-3.5 h-3.5 ${p.id === id ? 'text-white' : 'text-blue-500'}`} />
                    )}
                    <span>{p.monthName} {p.year}</span>
                  </div>
                ))}
              </div>
            </div>
          )}
        </div>

        {/* Program Title */}
        <h1 className="text-2xl sm:text-3xl font-black text-white tracking-tight mb-1">
          {courseData?.program?.title || activeProgram?.title || 'test oct'}
        </h1>

        {/* Program Description Subtitle */}
        <p className="text-xs sm:text-sm text-slate-400 font-medium max-w-xs mx-auto mb-5 leading-snug">
          {courseData?.program?.description || 'Program Description'}
        </p>

        {/* Metadata Badges Row */}
        <div className="flex items-center justify-center gap-3">
          <div className="inline-flex items-center gap-2 bg-white/10 border border-white/10 px-3.5 py-1.5 rounded-full backdrop-blur-md">
            <Clock className="w-3.5 h-3.5 text-blue-400" />
            <span className="text-xs font-bold text-white tracking-wide">
              {activeProgram?.totalVideos || 0} Videos
            </span>
          </div>
          <div className="inline-flex items-center gap-2 bg-white/10 border border-white/10 px-3.5 py-1.5 rounded-full backdrop-blur-md">
            <CheckCircle2 className="w-3.5 h-3.5 text-emerald-400" />
            <span className="text-xs font-bold text-white tracking-wide">
              {activeProgram?.completedVideos || 0} Done
            </span>
          </div>
        </div>

      </div>

      {/* Main Content Area */}
      <div className="px-4 -mt-4 relative z-30 space-y-6">
        
        {/* "YOUR PROGRESS" Card - Matches Screenshot 2 */}
        <div className="bg-white rounded-3xl p-6 shadow-sm border border-slate-100">
          <h3 className="text-[10px] font-black text-slate-400 uppercase tracking-widest mb-3">
            YOUR PROGRESS
          </h3>

          <div className="flex items-baseline justify-between mb-3">
            <span className="text-3xl font-black text-slate-900 tracking-tight">
              {activeProgram?.progressPercentage || 0}%
            </span>
            <span className="text-[10px] font-extrabold text-blue-600 uppercase tracking-wider bg-blue-50 px-3 py-1 rounded-md">
              COMPLETED
            </span>
          </div>

          <div className="h-1.5 w-full bg-slate-100 rounded-full overflow-hidden mb-5">
            <div 
              className="h-full bg-blue-600 rounded-full transition-all duration-700 ease-out"
              style={{ width: `${activeProgram?.progressPercentage || 0}%` }}
            />
          </div>

          {/* Big Blue Resume Course Button */}
          <button 
            onClick={handleResumeCourse}
            className="w-full py-4 bg-[#1859EB] hover:bg-[#1249c5] active:scale-[0.99] text-white rounded-2xl font-black text-base shadow-[0_8px_25px_rgba(24,89,235,0.35)] transition-all flex items-center justify-center gap-2.5 cursor-pointer"
          >
            <PlayCircle className="w-5 h-5 fill-white/20" /> Resume Course
          </button>
        </div>

        {/* "Curriculum" Section Header - Matches Screenshot 2 */}
        <div>
          <div className="flex items-center gap-3 mb-4">
            <div className="w-11 h-11 rounded-2xl bg-[#0F172A] text-white flex items-center justify-center shadow-md">
              <BookOpen className="w-5 h-5" />
            </div>
            <div>
              <h2 className="text-lg font-black text-slate-900 tracking-tight">Curriculum</h2>
              <p className="text-[10px] font-black text-slate-400 uppercase tracking-widest">
                {totalLectures} LECTURES
              </p>
            </div>
          </div>

          {/* Module List Cards */}
          {modules.length === 0 ? (
            <div className="bg-white rounded-2xl p-8 border border-slate-100 text-center text-slate-400 font-medium text-sm">
              Curriculum is empty right now.
            </div>
          ) : (
            <div className="space-y-3">
              {modules.map((module: any) => {
                const isExpanded = !!expandedModules[module.id];
                const modVideos = module.videos || [];
                const modCompleted = modVideos.filter((v: any) => v.isCompleted).length;
                const modProgress = modVideos.length > 0 ? Math.round((modCompleted / modVideos.length) * 100) : 0;

                return (
                  <div 
                    key={module.id} 
                    className="bg-white rounded-2xl border border-slate-100/90 shadow-sm overflow-hidden transition-all"
                  >
                    {/* Module Accordion Header */}
                    <div 
                      onClick={() => toggleModule(module.id)}
                      className="p-4 flex items-center justify-between cursor-pointer hover:bg-slate-50/60 transition-colors"
                    >
                      <div className="flex items-center gap-3 flex-1 min-w-0 pr-3">
                        <div className="w-10 h-10 rounded-xl bg-blue-50 text-blue-600 flex items-center justify-center shrink-0">
                          <Folder className="w-5 h-5 fill-current" />
                        </div>
                        <div className="min-w-0">
                          <h4 className="text-sm font-black text-slate-900 leading-tight truncate">
                            {module.title}
                          </h4>
                          <p className="text-xs font-semibold text-slate-400 mt-0.5">
                            {modVideos.length} Videos
                          </p>
                        </div>
                      </div>

                      <div className="flex items-center gap-3 shrink-0">
                        <span className="text-xs font-black text-slate-700">{modProgress}%</span>
                        {isExpanded ? (
                          <ChevronDown className="w-4 h-4 text-slate-400" />
                        ) : (
                          <ChevronRight className="w-4 h-4 text-slate-400" />
                        )}
                      </div>
                    </div>

                    {/* Videos inside Module */}
                    {isExpanded && modVideos.length > 0 && (
                      <div className="px-4 pb-4 pt-1 space-y-1 border-t border-slate-50">
                        {modVideos.map((video: any, vIdx: number) => {
                          const isCompleted = video.isCompleted;
                          return (
                            <div
                              key={video.id}
                              onClick={() => {
                                if (video.isAccessible !== false) {
                                  localStorage.setItem(`last_played_video_${id}`, video.id);
                                  localStorage.setItem('last_played_video_global', video.id);
                                  navigate(`/student/video/${video.id}`);
                                }
                              }}
                              className={`flex items-center justify-between py-2.5 px-3 rounded-xl transition-all ${
                                video.isAccessible === false 
                                  ? 'opacity-50 cursor-not-allowed' 
                                  : 'cursor-pointer hover:bg-blue-50/60 group'
                              }`}
                            >
                              <div className="flex items-center gap-3 flex-1 min-w-0 pr-2">
                                <div className="w-7 h-7 rounded-full bg-blue-50 text-blue-600 flex items-center justify-center shrink-0 group-hover:bg-blue-600 group-hover:text-white transition-colors">
                                  <Play className="w-3 h-3 fill-current translate-x-0.5" />
                                </div>
                                <div className="min-w-0 flex-1">
                                  <p className="text-xs font-bold text-slate-900 group-hover:text-blue-600 transition-colors truncate">
                                    {vIdx + 1}. {video.title}
                                  </p>
                                  {video.duration && (
                                    <p className="text-[10px] font-medium text-slate-400 mt-0.5">{video.duration}</p>
                                  )}
                                </div>
                              </div>

                              <div className="shrink-0 ml-2">
                                {isCompleted ? (
                                  <CheckCircle2 className="w-4 h-4 text-emerald-500 fill-emerald-500/20" />
                                ) : (
                                  <Circle className="w-4 h-4 text-slate-300 group-hover:text-blue-400 transition-colors" />
                                )}
                              </div>
                            </div>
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
