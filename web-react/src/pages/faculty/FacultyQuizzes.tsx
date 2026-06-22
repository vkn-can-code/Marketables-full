import React, { useState } from 'react';
import { HelpCircle, Plus, Edit2, Trash2, Video } from 'lucide-react';
import Modal from '../../components/Modal';
import { Toast, ThemedAlert } from '../../utils/alert';

import { adminApi } from '../../services/api';

export default function FacultyQuizzes() {
  const [quizzes, setQuizzes] = useState<any[]>([]);
  const [isAddModalOpen, setIsAddModalOpen] = useState(false);
  const [newQuizTitle, setNewQuizTitle] = useState('');
  const [linkedVideoId, setLinkedVideoId] = useState('');
  const [videos, setVideos] = useState<any[]>([]);

  React.useEffect(() => {
    fetchQuizzes();
    // For the dropdown, we need the videos
    adminApi.getContent().then(data => {
      const allVideos = data.flatMap((c: any) => c.modules.flatMap((m: any) => m.videos));
      setVideos(allVideos);
    });
  }, []);

  const fetchQuizzes = async () => {
    try {
      const data = await adminApi.getQuizzes();
      setQuizzes(data);
    } catch (err) {
      console.error(err);
    }
  };

  const handleAddQuiz = async () => {
    if (!newQuizTitle) return;
    try {
      await adminApi.createQuiz({
        title: newQuizTitle,
        videoId: linkedVideoId,
        questions: [] // Mock empty questions for now
      });
      setNewQuizTitle('');
      setLinkedVideoId('');
      setIsAddModalOpen(false);
      fetchQuizzes();
    } catch (err) {
      Toast.fire({ icon: 'error', title: "Failed to create quiz" });
    }
  };

  const handleDeleteQuiz = (id: string) => {
    ThemedAlert.fire({
      title: "Delete Quiz?",
      text: "Are you sure you want to delete this quiz?",
      icon: "warning",
      showCancelButton: true,
      confirmButtonText: "Yes, delete",
      cancelButtonText: "Cancel"
    }).then((result) => {
      if (result.isConfirmed) {
        setQuizzes(quizzes.filter(q => q.id !== id));
        Toast.fire({ icon: 'success', title: "Quiz deleted" });
      }
    });
  };

  return (
    <div className="max-w-7xl mx-auto space-y-8">
      <div className="flex justify-between items-end">
        <div>
          <h1 className="text-3xl font-bold text-white mb-2">Quiz Builder</h1>
          <p className="text-gray-400">Create quizzes and link them to your videos to test student knowledge.</p>
        </div>
        <button 
          onClick={() => setIsAddModalOpen(true)}
          className="bg-[#5eead4] hover:bg-[#4cc5b2] text-[#0B132B] px-5 py-2.5 rounded-xl font-bold flex items-center gap-2 transition-colors"
        >
          <Plus className="w-5 h-5" />
          Create Quiz
        </button>
      </div>

      <div className="grid grid-cols-1 md:grid-cols-2 xl:grid-cols-3 gap-6">
        {quizzes.map((quiz) => (
          <div key={quiz.id} className="bg-[#161616] border border-white/5 rounded-2xl p-6 relative overflow-hidden group">
            {/* Aesthetic accent */}
            <div className="absolute top-0 left-0 w-full h-1 bg-[#5eead4]/20 group-hover:bg-[#5eead4] transition-colors"></div>
            
            <div className="flex justify-between items-start mb-4 mt-2">
              <div className="w-12 h-12 bg-[#111111] rounded-xl flex items-center justify-center border border-white/10">
                <HelpCircle className="w-6 h-6 text-[#5eead4]" />
              </div>
              <div className="flex gap-2">
                <button className="p-2 text-gray-400 hover:text-blue-400 hover:bg-blue-400/10 rounded-lg transition-colors">
                  <Edit2 className="w-4 h-4" />
                </button>
                <button 
                  onClick={() => handleDeleteQuiz(quiz.id)}
                  className="p-2 text-gray-400 hover:text-red-400 hover:bg-red-400/10 rounded-lg transition-colors"
                >
                  <Trash2 className="w-4 h-4" />
                </button>
              </div>
            </div>

            <h3 className="text-xl font-bold text-white mb-1">{quiz.title}</h3>
            
            <div className="flex items-center gap-2 text-xs font-medium text-gray-400 mb-6 bg-white/5 w-fit px-2 py-1 rounded-md border border-white/5">
              <Video className="w-3 h-3" /> Linked: {quiz.video ? quiz.video.title : quiz.videoId}
            </div>

            <div className="flex justify-between pt-4 border-t border-white/5">
              <div className="text-center">
                <p className="text-xs text-gray-500 uppercase tracking-wider mb-1">Questions</p>
                <p className="text-lg font-bold text-white">{quiz.questions?.length || 0}</p>
              </div>
              <div className="w-px bg-white/5"></div>
              <div className="text-center">
                <p className="text-xs text-gray-500 uppercase tracking-wider mb-1">Responses</p>
                <p className="text-lg font-bold text-[#5eead4]">{quiz.attempts?.length || 0}</p>
              </div>
            </div>
          </div>
        ))}
        
        <div 
          onClick={() => setIsAddModalOpen(true)}
          className="border-2 border-dashed border-white/10 rounded-2xl p-6 flex flex-col items-center justify-center text-center hover:bg-white/5 hover:border-[#5eead4]/30 transition-all cursor-pointer min-h-[250px]"
        >
          <div className="w-16 h-16 bg-white/5 rounded-full flex items-center justify-center mb-4 text-gray-500">
            <Plus className="w-8 h-8" />
          </div>
          <h3 className="text-lg font-bold text-white mb-2">Create New Quiz</h3>
          <p className="text-sm text-gray-500 max-w-[200px]">Start building a new assessment for your students.</p>
        </div>
      </div>

      <Modal isOpen={isAddModalOpen} onClose={() => setIsAddModalOpen(false)} title="Create New Quiz">
        <div className="space-y-4">
          <div>
            <label className="block text-xs font-medium text-gray-400 mb-1.5">Quiz Title</label>
            <input 
              type="text"
              value={newQuizTitle}
              onChange={(e) => setNewQuizTitle(e.target.value)}
              className="w-full bg-[#111111] border border-white/10 rounded-xl px-4 py-3 text-white focus:outline-none focus:border-[#5eead4]/50 transition-colors"
              placeholder="e.g. Risk Management Test"
            />
          </div>
          <div>
            <label className="block text-xs font-medium text-gray-400 mb-1.5">Link to Video (Optional)</label>
            <select 
              value={linkedVideoId}
              onChange={e => setLinkedVideoId(e.target.value)}
              className="w-full bg-[#111111] border border-white/10 rounded-xl px-4 py-3 text-white focus:outline-none focus:border-[#5eead4]/50 transition-colors appearance-none"
            >
              <option value="">Do not link yet</option>
              {videos.map(v => (
                <option key={v.id} value={v.id}>{v.title}</option>
              ))}
            </select>
          </div>
          <div className="pt-4 flex gap-3">
            <button
              onClick={() => setIsAddModalOpen(false)}
              className="flex-1 px-4 py-3 border border-white/10 rounded-xl text-gray-400 hover:bg-white/5 transition-colors font-medium"
            >
              Cancel
            </button>
            <button
              onClick={handleAddQuiz}
              className="flex-1 px-4 py-3 bg-[#5eead4] text-[#0B132B] rounded-xl hover:bg-[#4cc5b2] transition-colors font-bold"
            >
              Continue Builder
            </button>
          </div>
        </div>
      </Modal>
    </div>
  );
}
