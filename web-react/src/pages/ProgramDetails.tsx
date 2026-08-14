import React, { useState, useEffect } from 'react';
import { useParams, useNavigate } from 'react-router-dom';
import { Star, CheckCircle, Clock, Globe, Award, ChevronDown, ChevronUp, PlayCircle } from 'lucide-react';
import { publicApi } from '../services/api';

export default function ProgramDetails() {
  const { id } = useParams();
  const navigate = useNavigate();
  const [openModule, setOpenModule] = useState<number | null>(0);
  const [program, setProgram] = useState<any>(null);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    if (id) {
      publicApi.getProgramDetails(id)
        .then(data => setProgram(data))
        .catch(err => console.error(err))
        .finally(() => setLoading(false));
    }
  }, [id]);

  const toggleModule = (index: number) => {
    setOpenModule(openModule === index ? null : index);
  };

  if (loading) {
    return <div className="min-h-screen flex items-center justify-center">Loading...</div>;
  }

  if (!program) {
    return <div className="min-h-screen flex items-center justify-center">Program not found</div>;
  }

  const totalVideos = program.modules?.reduce((acc: number, mod: any) => acc + (mod.videos?.length || 0), 0) || 0;

  return (
    <div className="bg-white min-h-screen font-sans">
      {/* Hero Banner */}
      <div className="bg-gradient-to-br from-[#0B1120] to-[#1E293B] text-white">
        <div className="max-w-7xl mx-auto px-6 lg:px-12 py-12 md:py-24 flex flex-col md:flex-row gap-12 items-center relative overflow-hidden">
          <div className="absolute top-0 right-0 w-[500px] h-[500px] bg-blue-500/10 rounded-full blur-[100px] pointer-events-none"></div>
          
          <div className="flex-1 max-w-2xl relative z-10">
            <div className="flex items-center gap-2 mb-6">
              <span className="text-xs font-bold uppercase tracking-widest text-blue-400 bg-blue-400/10 px-4 py-1.5 rounded-full border border-blue-400/20">
                Professional Certificate
              </span>
            </div>
            <h1 className="text-4xl md:text-5xl lg:text-6xl font-black mb-6 leading-tight tracking-tight">
              {program.title}
            </h1>
            <p className="text-lg text-slate-300 mb-8 font-medium leading-relaxed">
              {program.description}
            </p>
            <div className="flex items-center gap-4 mb-10 text-sm text-slate-400 font-medium">
              <div className="flex items-center gap-1 font-bold text-white">
                <span className="text-lg">4.8</span>
                <Star className="text-yellow-400 fill-yellow-400" size={16} />
              </div>
              <span className="underline cursor-pointer hover:text-white transition-colors">12,504 ratings</span>
              <span>•</span>
              <span>45,210 already enrolled</span>
            </div>
            <div className="flex flex-col sm:flex-row gap-4">
              <button 
                onClick={() => navigate(`/checkout/${program.id}`)}
                className="bg-blue-600 text-white font-bold px-10 py-4 rounded-2xl shadow-[0_0_30px_rgba(37,99,235,0.3)] hover:bg-blue-500 hover:shadow-[0_0_40px_rgba(37,99,235,0.5)] transition-all text-lg transform hover:-translate-y-1"
              >
                Enroll for ₹{program.price || 'Free'}
              </button>
            </div>
            <p className="mt-6 text-sm text-slate-400 font-medium">
              <span className="text-white font-bold">{program.accessDays || 90}-Days Access.</span> Starts immediately.
            </p>
          </div>
          
          {/* Right side stat cards */}
          <div className="w-full md:w-80 bg-white/10 backdrop-blur-xl p-8 rounded-[2rem] border border-white/10 flex flex-col gap-8 relative z-10">
            <div className="flex items-start gap-4">
              <Clock className="text-blue-400 mt-1 flex-shrink-0" size={24} />
              <div>
                <h4 className="font-bold text-white mb-1">Beginner Level</h4>
                <p className="text-sm text-slate-400">No prior experience required.</p>
              </div>
            </div>
            <div className="flex items-start gap-4">
              <Award className="text-blue-400 mt-1 flex-shrink-0" size={24} />
              <div>
                <h4 className="font-bold text-white mb-1">Earn a Certificate</h4>
                <p className="text-sm text-slate-400">Add to your LinkedIn profile.</p>
              </div>
            </div>
            <div className="flex items-start gap-4">
              <Globe className="text-blue-400 mt-1 flex-shrink-0" size={24} />
              <div>
                <h4 className="font-bold text-white mb-1">100% Online</h4>
                <p className="text-sm text-slate-400">Learn at your own pace within {program.accessDays} days.</p>
              </div>
            </div>
          </div>
        </div>
      </div>

      <div className="max-w-7xl mx-auto px-6 lg:px-12 py-20 flex flex-col lg:flex-row gap-16">
        {/* Main Content Column */}
        <div className="flex-1">
          {/* Skills Section */}
          <section className="mb-20">
            <h2 className="text-3xl font-black text-[#0B1120] mb-8 tracking-tight">Skills you'll gain</h2>
            <div className="flex flex-wrap gap-3">
              {['Industry Standard', 'Practical Knowledge', 'Expert Techniques', 'Project Building', 'Career Prep', 'Networking'].map(skill => (
                <div key={skill} className="px-5 py-2.5 bg-slate-100 text-slate-700 font-bold rounded-xl text-sm border border-slate-200 hover:border-slate-300 transition-colors cursor-default">
                  {skill}
                </div>
              ))}
            </div>
          </section>

          {/* About Section */}
          <section className="mb-20">
            <h2 className="text-3xl font-black text-[#0B1120] mb-6 tracking-tight">About this Program</h2>
            <p className="text-slate-600 leading-relaxed mb-6 text-lg">
              This intensive program is designed to take you from fundamentals to advanced concepts used by top industry professionals. Over the course of the modules, you'll learn through structured, step-by-step videos and apply your knowledge immediately.
            </p>
            <p className="text-slate-600 leading-relaxed text-lg">
              By the end of the program, you will have the practical skills needed to excel and a verifiable certificate demonstrating your proficiency.
            </p>
          </section>

          {/* Syllabus Section */}
          <section className="mb-20">
            <h2 className="text-3xl font-black text-[#0B1120] mb-4 tracking-tight">Syllabus</h2>
            <p className="text-slate-500 font-medium mb-10 text-lg">{program.modules?.length || 0} modules • {totalVideos} videos</p>
            
            <div className="border border-slate-200 rounded-[2rem] overflow-hidden shadow-sm bg-white">
              {program.modules?.map((mod: any, idx: number) => (
                <div key={idx} className="border-b border-slate-100 last:border-b-0">
                  <button 
                    onClick={() => toggleModule(idx)}
                    className="w-full text-left px-8 py-6 flex items-center justify-between hover:bg-slate-50 focus:outline-none transition-colors"
                  >
                    <div>
                      <h3 className="font-bold text-[#0B1120] text-lg mb-2">{mod.title}</h3>
                      <p className="text-sm text-slate-500 font-medium">{mod.videos?.length || 0} videos</p>
                    </div>
                    <div className="w-10 h-10 rounded-full bg-slate-100 flex items-center justify-center">
                      {openModule === idx ? <ChevronUp className="text-slate-600" /> : <ChevronDown className="text-slate-600" />}
                    </div>
                  </button>
                  {openModule === idx && (
                    <div className="px-8 py-6 bg-[#F8FAFC] border-t border-slate-100">
                      <p className="text-slate-600 mb-6 text-sm leading-relaxed font-medium">
                        In this module, we dive deep into the core concepts. You will watch expert-led lectures and complete practical quizzes to test your knowledge.
                      </p>
                      <ul className="space-y-4">
                        {mod.videos?.map((vid: any, vIdx: number) => (
                          <li key={vIdx} className="flex items-center gap-4 text-sm text-[#0B1120] font-medium bg-white p-4 rounded-xl border border-slate-100 shadow-sm">
                            <PlayCircle size={20} className="text-blue-500 flex-shrink-0" /> 
                            {vid.title}
                          </li>
                        ))}
                        {(!mod.videos || mod.videos.length === 0) && (
                          <li className="text-sm text-slate-400 italic p-4">No videos available in this module yet.</li>
                        )}
                      </ul>
                    </div>
                  )}
                </div>
              ))}
            </div>
          </section>
        </div>

        {/* Right Sidebar (Instructor) */}
        <div className="w-full lg:w-96 flex-shrink-0">
          <div className="sticky top-32 bg-white border border-slate-200 rounded-[2rem] p-8 shadow-sm">
            <h2 className="text-xl font-black text-[#0B1120] mb-8 uppercase tracking-wider text-sm">Instructor</h2>
            <div className="flex gap-4 items-center mb-6">
              <div className="w-16 h-16 rounded-full bg-gradient-to-tr from-blue-600 to-indigo-600 flex items-center justify-center text-white text-xl font-black shadow-md">
                MA
              </div>
              <div>
                <h3 className="font-bold text-[#0B1120] text-lg">Marketable Academy</h3>
                <p className="text-sm text-blue-600 font-bold">Expert Instructors</p>
              </div>
            </div>
            <p className="text-sm text-slate-600 leading-relaxed mb-8 font-medium">
              Our instructors are industry veterans with years of practical experience, dedicated to bringing you the most relevant and up-to-date knowledge.
            </p>
            <div className="flex flex-col gap-3">
              <div className="flex items-center gap-3 text-sm font-bold text-slate-700 bg-slate-50 p-3 rounded-xl border border-slate-100">
                <Award size={18} className="text-yellow-500" /> Premium Content
              </div>
              <div className="flex items-center gap-3 text-sm font-bold text-slate-700 bg-slate-50 p-3 rounded-xl border border-slate-100">
                <Star size={18} className="text-yellow-500 fill-yellow-500" /> 4.8 Average Rating
              </div>
            </div>
          </div>
        </div>
      </div>
    </div>
  );
}
