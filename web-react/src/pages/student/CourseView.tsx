import React, { useEffect, useState } from 'react';
import { useParams, Link, useNavigate } from 'react-router-dom';
import { studentApi } from '../../services/api';
import StudentModuleTree from '../../components/StudentModuleTree';
import { Calendar, Lock, ChevronRight, CheckCircle2, PlayCircle, BookOpen, Clock, Award, ChevronDown } from 'lucide-react';

export default function CourseView() {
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
      <div className="p-8 flex justify-center items-center h-full">
        <div className="animate-spin rounded-full h-8 w-8 border-b-2 border-blue-600"></div>
      </div>
    );
  }

  if (programs.length === 0) {
    return <div className="p-8 text-center text-gray-400">No courses available.</div>;
  }

  const activeProgram = programs.find(p => p.id === id);

  return (
    <div className="bg-white min-h-full font-sans pb-20">
      
      {/* Premium Hero Section */}
      <div className="bg-[#0B1120] text-white relative border-b border-gray-800">
        <div className="absolute inset-0 overflow-hidden pointer-events-none">
          <div className="absolute top-0 right-0 w-1/2 h-full bg-gradient-to-l from-blue-900/40 to-transparent"></div>
          <div className="absolute bottom-0 left-10 w-96 h-96 bg-blue-600/10 blur-[100px] rounded-full"></div>
        </div>

        <div className="max-w-6xl mx-auto px-6 py-12 lg:py-20 relative z-10 flex flex-col md:flex-row gap-12 items-center">
          
          <div className="flex-1 space-y-6">
            {/* Breadcrumb / Program Selector */}
            <div className="relative inline-block">
              <button 
                onClick={() => setShowProgramSelector(!showProgramSelector)}
                className="flex items-center gap-2 text-sm font-bold text-blue-400 hover:text-blue-300 transition-colors uppercase tracking-wider bg-blue-900/30 px-3 py-1.5 rounded-full"
              >
                {activeProgram?.monthName} {activeProgram?.year} <ChevronDown className="w-4 h-4" />
              </button>
              
              {showProgramSelector && (
                <div className="absolute top-full left-0 mt-2 w-64 bg-white rounded-xl shadow-2xl border border-gray-100 overflow-hidden z-50 animate-in fade-in slide-in-from-top-2">
                  <div className="p-2 space-y-1">
                    {programs.map(p => (
                      <div 
                        key={p.id}
                        onClick={() => {
                          setShowProgramSelector(false);
                          if (p.isLocked) navigate(`/checkout/${p.id}`);
                          else navigate(`/student/program/${p.id}`);
                        }}
                        className={`flex items-center gap-3 p-2 rounded-lg cursor-pointer text-sm font-medium ${p.id === id ? 'bg-blue-50 text-blue-700' : 'text-gray-700 hover:bg-gray-50'}`}
                      >
                        {p.isLocked ? <Lock className="w-4 h-4 text-gray-400" /> : <Calendar className="w-4 h-4 text-blue-500" />}
                        {p.monthName} {p.year}
                      </div>
                    ))}
                  </div>
                </div>
              )}
            </div>

            <h1 className="text-4xl md:text-5xl font-extrabold tracking-tight leading-tight">
              {courseData?.program?.title || 'Advanced Masterclass'}
            </h1>
            
            <p className="text-gray-400 text-lg max-w-2xl leading-relaxed">
              {courseData?.program?.description || 'Master the essential skills and take your career to the next level with our comprehensive monthly curriculum.'}
            </p>

            <div className="flex flex-wrap items-center gap-6 text-sm font-medium text-gray-300">
              <span className="flex items-center gap-2"><Clock className="w-4 h-4 text-gray-400" /> {activeProgram?.totalVideos || 0} Video Lessons</span>
              <span className="flex items-center gap-2"><CheckCircle2 className="w-4 h-4 text-gray-400" /> {activeProgram?.completedVideos || 0} Completed</span>
              <span className="flex items-center gap-2"><Award className="w-4 h-4 text-gray-400" /> Certificate Included</span>
            </div>
          </div>

        </div>
      </div>

      {/* Main Content Layout */}
      <div className="max-w-6xl mx-auto px-6 py-12 flex flex-col lg:flex-row gap-12 items-start">
        
        {/* Left Column: Curriculum */}
        <div className="flex-1 w-full">
          <div className="mb-8">
            <h2 className="text-2xl font-bold text-gray-900 mb-2">Course Content</h2>
            <p className="text-gray-500 text-sm">{activeProgram?.totalVideos || 0} lectures • Access is limited to active subscriptions</p>
          </div>

          <div className="bg-white rounded-2xl border border-gray-200 overflow-hidden shadow-sm">
            {(!courseData?.modules || courseData.modules.length === 0) ? (
              <div className="p-12 text-center flex flex-col items-center">
                <BookOpen className="w-12 h-12 text-gray-300 mb-4" />
                <h3 className="text-lg font-bold text-gray-900">Curriculum is empty</h3>
                <p className="text-gray-500">Modules and videos will appear here soon.</p>
              </div>
            ) : (
              courseData.modules.map((module: any) => (
                <StudentModuleTree 
                  key={module.id} 
                  module={module} 
                  depth={0} 
                  programId={activeProgram?.id}
                  subscriptionStatus={activeProgram?.subscriptionStatus || 'NONE'}
                />
              ))
            )}
          </div>
        </div>

        {/* Right Column: Progress & Actions */}
        <div className="w-full lg:w-80 flex-shrink-0 sticky top-6 space-y-6">
          
          <div className="bg-white rounded-2xl border border-gray-200 p-6 shadow-sm">
            <h3 className="text-lg font-bold text-gray-900 mb-4">Your Progress</h3>
            
            <div className="flex items-end justify-between mb-2">
              <span className="text-3xl font-black text-blue-600">{activeProgram?.progressPercentage || 0}%</span>
              <span className="text-sm font-medium text-gray-500 mb-1">Completed</span>
            </div>
            
            <div className="h-2 w-full bg-gray-100 rounded-full overflow-hidden mb-6">
              <div className="h-full bg-blue-600 rounded-full transition-all duration-1000" style={{ width: `${activeProgram?.progressPercentage || 0}%` }}></div>
            </div>

            <button className="w-full py-3.5 bg-blue-600 hover:bg-blue-700 text-white rounded-xl font-bold shadow-md shadow-blue-600/20 transition-all flex items-center justify-center gap-2">
              <PlayCircle className="w-5 h-5" /> Resume Course
            </button>
          </div>

          <div className="bg-blue-50 rounded-2xl border border-blue-100 p-6">
            <div className="w-10 h-10 bg-blue-100 rounded-full flex items-center justify-center text-blue-600 mb-4">
              <Award className="w-5 h-5" />
            </div>
            <h4 className="font-bold text-gray-900 mb-2">Earn Your Certificate</h4>
            <p className="text-sm text-gray-600 leading-relaxed mb-4">
              Complete 100% of the videos in this program to automatically earn your verifiable completion certificate.
            </p>
          </div>

        </div>

      </div>
    </div>
  );
}
