import React, { useEffect, useState } from 'react';
import { useParams, Link, useNavigate } from 'react-router-dom';
import { studentApi } from '../../services/api';
import StudentModuleTree from '../../components/StudentModuleTree';
import { Calendar, Lock, ChevronRight, CheckCircle2, PlayCircle, BookOpen, Clock, Award, ChevronDown, Play, Library } from 'lucide-react';

export default function DesktopCourseView() {
  const { id } = useParams();
  const navigate = useNavigate();
  const [courseData, setCourseData] = useState<any>(null);
  const [programs, setPrograms] = useState<any[]>([]);
  const [loading, setLoading] = useState(true);
  const [showProgramSelector, setShowProgramSelector] = useState(false);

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
        setLoading(false);
      })
      .catch(err => {
        console.error(err);
        setLoading(false);
      });
  }, [id, navigate]);

  if (loading) {
    return (
      <div className="p-8 flex justify-center items-center h-[calc(100vh-64px)]">
        <div className="animate-spin rounded-full h-12 w-12 border-b-2 border-brand-primary"></div>
      </div>
    );
  }

  if (programs.length === 0) {
    return (
      <div className="flex flex-col items-center justify-center h-[calc(100vh-64px)] bg-gray-50">
        <Library className="w-16 h-16 text-gray-300 mb-4" />
        <h2 className="text-xl font-bold text-gray-900 mb-2">No Courses Available</h2>
        <p className="text-gray-500">You don't have access to any programs right now.</p>
      </div>
    );
  }

  const activeProgram = programs.find(p => p.id === id);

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

    const accessibleVideos = allVideos.filter(v => v.isAccessible !== false);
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

  return (
    <div className="bg-[#F8FAFC] min-h-[calc(100vh-64px)] font-sans pb-24 relative overflow-hidden">
      
      {/* Background Decorative Gradients */}
      <div className="absolute top-0 left-0 w-full h-[500px] bg-gradient-to-b from-blue-900/5 to-transparent pointer-events-none"></div>
      <div className="absolute top-[-20%] left-[-10%] w-[50%] h-[50%] bg-blue-400/10 blur-[120px] rounded-full pointer-events-none"></div>
      <div className="absolute top-[10%] right-[-5%] w-[40%] h-[40%] bg-indigo-500/10 blur-[100px] rounded-full pointer-events-none"></div>

      <div className="max-w-[1400px] mx-auto px-8 xl:px-12 pt-10 relative z-10">
        
        {/* Floating Glass Header */}
        <div className="bg-[#0A0F1D] rounded-[2.5rem] p-10 md:p-14 relative overflow-hidden shadow-2xl mb-12">
          {/* Abstract Shapes Inside Header */}
          <div className="absolute inset-0 opacity-20 pointer-events-none">
            <div className="absolute -top-32 -right-32 w-96 h-96 bg-brand-primary rounded-full blur-[100px]"></div>
            <div className="absolute -bottom-40 -left-20 w-80 h-80 bg-blue-600 rounded-full blur-[90px]"></div>
          </div>
          
          <div className="relative z-10 flex flex-col md:flex-row justify-between items-start md:items-end gap-8">
            <div className="flex-1">
              
              {/* Program Switcher */}
              <div className="relative inline-block mb-6">
                <button 
                  onClick={() => setShowProgramSelector(!showProgramSelector)}
                  className="flex items-center gap-3 text-[12px] font-bold text-white hover:bg-white/10 transition-colors uppercase tracking-widest bg-white/5 backdrop-blur-md px-5 py-2.5 rounded-full border border-white/10 shadow-lg"
                >
                  <Calendar className="w-4 h-4 text-brand-primary" />
                  {activeProgram?.monthName} {activeProgram?.year} 
                  <ChevronDown className="w-4 h-4 text-gray-400 ml-1" />
                </button>
                
                {showProgramSelector && (
                  <div className="absolute top-full left-0 mt-3 w-72 bg-white/95 backdrop-blur-xl rounded-2xl shadow-[0_20px_50px_rgba(0,0,0,0.15)] border border-gray-100 overflow-hidden z-50 animate-in fade-in slide-in-from-top-2">
                    <div className="p-2 space-y-1 max-h-[300px] overflow-y-auto custom-scrollbar">
                      {programs.map(p => (
                        <div 
                          key={p.id}
                          onClick={() => {
                            setShowProgramSelector(false);
                            navigate(`/student/program/${p.id}`);
                          }}
                          className={`flex items-center justify-between p-3.5 rounded-xl cursor-pointer text-sm font-bold transition-all ${p.id === id ? 'bg-brand-primary/10 text-brand-darkest border border-brand-primary/20' : 'text-gray-700 hover:bg-gray-100 border border-transparent'}`}
                        >
                          <div className="flex items-center gap-3">
                            {p.isLocked ? <Lock className={`w-4 h-4 ${p.id === id ? 'text-brand-darkest' : 'text-gray-400'}`} /> : <BookOpen className={`w-4 h-4 ${p.id === id ? 'text-brand-darkest' : 'text-blue-500'}`} />}
                            <span>{p.monthName} {p.year}</span>
                          </div>
                          {p.id === id && <div className="w-2 h-2 rounded-full bg-brand-primary"></div>}
                        </div>
                      ))}
                    </div>
                  </div>
                )}
              </div>

              <h1 className="text-4xl md:text-5xl lg:text-6xl font-black text-white tracking-tight leading-[1.1] mb-5">
                {courseData?.program?.title || 'Advanced Masterclass'}
              </h1>
              
              <p className="text-gray-400 text-lg font-medium max-w-2xl leading-relaxed">
                {courseData?.program?.description || 'Master the essential skills and take your career to the next level with our comprehensive curriculum.'}
              </p>
            </div>

            <div className="flex items-center gap-4 shrink-0">
              <div className="flex flex-col items-center justify-center bg-white/5 border border-white/10 w-24 h-24 rounded-2xl backdrop-blur-md">
                <span className="text-2xl font-black text-white">{activeProgram?.totalVideos || 0}</span>
                <span className="text-[10px] text-gray-400 font-bold uppercase tracking-widest mt-1">Lectures</span>
              </div>
              <div className="flex flex-col items-center justify-center bg-brand-primary/10 border border-brand-primary/20 w-24 h-24 rounded-2xl backdrop-blur-md">
                <span className="text-2xl font-black text-brand-primary">{activeProgram?.completedVideos || 0}</span>
                <span className="text-[10px] text-brand-primary/70 font-bold uppercase tracking-widest mt-1">Completed</span>
              </div>
            </div>
          </div>
        </div>

        {/* Two Column Layout for PC */}
        <div className="grid grid-cols-1 lg:grid-cols-12 gap-10 items-start">
          
          {/* Left Column: Curriculum */}
          <div className="lg:col-span-8 flex flex-col gap-6">
            <div className="flex items-center justify-between">
              <div className="flex items-center gap-3">
                <div className="w-12 h-12 rounded-2xl bg-white shadow-sm border border-gray-100 flex items-center justify-center text-blue-600">
                  <Library className="w-6 h-6" />
                </div>
                <div>
                  <h2 className="text-2xl font-black text-gray-900">Curriculum</h2>
                  <p className="text-xs font-bold text-gray-500 uppercase tracking-widest mt-1">Modules & Lessons</p>
                </div>
              </div>
            </div>

            <div className="bg-white rounded-[2rem] border border-gray-100 shadow-[0_8px_40px_rgba(0,0,0,0.03)] overflow-hidden">
              {(!courseData?.modules || courseData.modules.length === 0) ? (
                <div className="p-16 text-center flex flex-col items-center">
                  <div className="w-24 h-24 bg-gray-50 rounded-full flex items-center justify-center mb-6">
                    <BookOpen className="w-10 h-10 text-gray-300" />
                  </div>
                  <h3 className="text-xl font-black text-gray-900 mb-2">Curriculum is empty</h3>
                  <p className="text-gray-500 font-medium">Modules and videos will appear here soon.</p>
                </div>
              ) : (
                <div className="divide-y divide-gray-50/80 p-4">
                  {courseData.modules.map((module: any) => (
                    <StudentModuleTree 
                      key={module.id} 
                      module={module} 
                      depth={0} 
                      programId={activeProgram?.id}
                      subscriptionStatus={activeProgram?.subscriptionStatus || 'NONE'}
                    />
                  ))}
                </div>
              )}
            </div>
          </div>

          {/* Right Column: Progress & Actions */}
          <div className="lg:col-span-4 flex flex-col gap-8 sticky top-8">
            
            <div className="bg-white rounded-[2rem] border border-gray-100 p-8 shadow-[0_8px_40px_rgba(0,0,0,0.04)] relative overflow-hidden group">
              <div className="absolute -right-10 -top-10 w-40 h-40 bg-brand-primary/10 rounded-full blur-3xl group-hover:bg-brand-primary/20 transition-all duration-500"></div>
              
              <h3 className="text-xs font-black text-gray-400 uppercase tracking-widest mb-6 flex items-center gap-2">
                <Award className="w-4 h-4 text-brand-primary" /> Your Progress
              </h3>
              
              <div className="flex items-end justify-between mb-4 relative z-10">
                <div>
                  <span className="text-6xl font-black text-gray-900 tracking-tighter">{activeProgram?.progressPercentage || 0}%</span>
                </div>
                <span className="text-[10px] font-bold text-green-700 uppercase tracking-widest bg-green-50 border border-green-100 px-3 py-1.5 rounded-lg mb-2">
                  Completed
                </span>
              </div>
              
              <div className="h-3 w-full bg-gray-50 rounded-full overflow-hidden mb-8 shadow-inner border border-gray-100 relative z-10">
                <div 
                  className="h-full bg-brand-primary rounded-full transition-all duration-1000 ease-out shadow-[0_0_10px_rgba(226,248,53,0.8)]" 
                  style={{ width: `${activeProgram?.progressPercentage || 0}%` }}
                ></div>
              </div>

              <button 
                onClick={handleResumeCourse}
                className="w-full py-4 bg-[#0A0F1D] hover:bg-[#131b2f] text-white rounded-2xl font-black tracking-wide shadow-lg hover:shadow-xl hover:-translate-y-1 active:scale-[0.99] transition-all flex items-center justify-center gap-3 relative overflow-hidden group/btn cursor-pointer"
              >
                <div className="absolute inset-0 bg-gradient-to-r from-transparent via-white/10 to-transparent -translate-x-full group-hover/btn:translate-x-full duration-1000 ease-in-out transition-transform"></div>
                <Play className="w-5 h-5 text-brand-primary" fill="currentColor" /> Resume Course
              </button>
            </div>

            {/* Quick Stats or Gamification Box */}
            <div className="bg-gradient-to-br from-blue-600 to-indigo-700 rounded-[2rem] p-8 text-white shadow-xl relative overflow-hidden">
              <div className="absolute top-0 right-0 w-32 h-32 bg-white/10 rounded-bl-[100px]"></div>
              
              <h3 className="text-lg font-black mb-2 relative z-10">Keep it up!</h3>
              <p className="text-blue-100 text-sm font-medium leading-relaxed mb-6 relative z-10 max-w-[90%]">
                Consistent learning is the key to mastery. You're doing great!
              </p>
              
              <div className="flex items-center gap-4 relative z-10">
                <div className="w-12 h-12 bg-white/20 rounded-xl flex items-center justify-center backdrop-blur-md">
                  <CheckCircle2 className="w-6 h-6 text-white" />
                </div>
                <div>
                  <p className="text-2xl font-black">{activeProgram?.completedVideos || 0}</p>
                  <p className="text-[10px] text-blue-200 uppercase tracking-widest font-bold">Videos Done</p>
                </div>
              </div>
            </div>

          </div>
        </div>

      </div>
    </div>
  );
}
