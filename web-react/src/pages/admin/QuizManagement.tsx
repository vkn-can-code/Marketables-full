import React, { useEffect, useState } from 'react';
import { PlusCircle, HelpCircle } from 'lucide-react';
import { adminApi } from '../../services/api';
import Modal from '../../components/Modal';
import { Toast } from '../../utils/alert';

export default function QuizManagement() {
  const [quizzes, setQuizzes] = useState<any[]>([]);
  const [isModalOpen, setIsModalOpen] = useState(false);
  const [quizTitle, setQuizTitle] = useState('');
  const [videoId, setVideoId] = useState('');

  useEffect(() => {
    fetchQuizzes();
  }, []);

  const fetchQuizzes = () => {
    adminApi.getQuizzes()
      .then(data => setQuizzes(data))
      .catch(err => console.error('Failed to fetch quizzes', err));
  };

  const handleCreateQuiz = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!quizTitle.trim() || !videoId.trim()) return;

    try {
      await adminApi.createQuiz({
        title: quizTitle,
        videoId: videoId,
        questions: [] // Empty questions to start
      });
      setIsModalOpen(false);
      setQuizTitle('');
      setVideoId('');
      fetchQuizzes();
      Toast.fire({ icon: 'success', title: "Quiz created successfully" });
    } catch (e) {
      Toast.fire({ icon: 'error', title: "Error creating quiz. Ensure the Video ID is correct and doesn't already have a quiz." });
    }
  };

  return (
    <div className="max-w-7xl mx-auto space-y-8">
      <div className="flex justify-between items-end">
        <div>
          <h1 className="text-2xl font-bold text-white mb-2">Quiz Management</h1>
          <p className="text-gray-400">Create interactive multiple-choice assessments bound to specific videos.</p>
        </div>
        <button 
          onClick={() => setIsModalOpen(true)}
          className="flex items-center gap-2 px-4 py-2 bg-[#E2F835] text-[#111111] font-bold rounded-lg hover:bg-[#c9dc2e] transition-colors"
        >
          <PlusCircle className="w-5 h-5" />
          Create Quiz
        </button>
      </div>

      <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
        {quizzes.length === 0 && (
          <div className="col-span-full p-8 text-center text-gray-500 border border-white/5 rounded-2xl bg-[#161616]">
            No quizzes found. Create one to get started.
          </div>
        )}

        {quizzes.map(quiz => {
          const numQuestions = quiz.questions?.length || 0;
          return (
            <div key={quiz.id} className="bg-[#161616] border border-white/5 rounded-2xl p-6 relative overflow-hidden group">
              <div className="flex justify-between items-start mb-4">
                <div className="w-10 h-10 rounded-xl bg-purple-500/10 flex items-center justify-center border border-purple-500/20">
                  <HelpCircle className="w-5 h-5 text-purple-400" />
                </div>
                {numQuestions > 0 ? (
                  <span className="text-xs font-bold text-green-400 bg-green-400/10 px-2 py-1 rounded">Active</span>
                ) : (
                  <span className="text-xs font-bold text-yellow-400 bg-yellow-400/10 px-2 py-1 rounded">Draft</span>
                )}
              </div>
              
              <h3 className="text-xl font-bold text-white mb-2">{quiz.title}</h3>
              <p className="text-gray-400 text-sm mb-4">Linked to Video: {quiz.video?.title || quiz.videoId}. Contains {numQuestions} questions.</p>
              
              <div className="flex gap-2">
                <button className="flex-1 py-2 text-sm text-[#111111] bg-[#E2F835] rounded-lg font-bold hover:bg-[#c9dc2e] transition-colors">
                  {numQuestions > 0 ? 'Edit Questions' : 'Build Quiz'}
                </button>
              </div>
            </div>
          );
        })}
      </div>

      {/* Create Quiz Modal */}
      <Modal 
        isOpen={isModalOpen} 
        onClose={() => setIsModalOpen(false)} 
        title="Create New Quiz"
      >
        <form onSubmit={handleCreateQuiz} className="space-y-4">
          <div>
            <label className="block text-sm font-medium text-gray-400 mb-2">Quiz Title</label>
            <input
              type="text"
              required
              autoFocus
              value={quizTitle}
              onChange={(e) => setQuizTitle(e.target.value)}
              className="w-full px-4 py-3 bg-[#111111] border border-white/10 rounded-xl text-white placeholder-gray-500 focus:outline-none focus:ring-2 focus:ring-[#E2F835] transition-all"
              placeholder="e.g. End of Video Assessment"
            />
          </div>
          <div>
            <label className="block text-sm font-medium text-gray-400 mb-2">Video ID</label>
            <input
              type="text"
              required
              value={videoId}
              onChange={(e) => setVideoId(e.target.value)}
              className="w-full px-4 py-3 bg-[#111111] border border-white/10 rounded-xl text-white placeholder-gray-500 focus:outline-none focus:ring-2 focus:ring-[#E2F835] transition-all"
              placeholder="Paste exact Video ID"
            />
            <p className="text-xs text-gray-500 mt-2">The video this quiz will appear after.</p>
          </div>
          <div className="flex gap-3 pt-4">
            <button
              type="button"
              onClick={() => setIsModalOpen(false)}
              className="flex-1 px-4 py-3 border border-white/10 rounded-xl text-gray-400 hover:text-white hover:bg-white/5 transition-all font-medium"
            >
              Cancel
            </button>
            <button
              type="submit"
              className="flex-1 px-4 py-3 bg-[#E2F835] text-[#111111] rounded-xl hover:bg-[#d0e52b] transition-all font-bold"
            >
              Create Quiz
            </button>
          </div>
        </form>
      </Modal>
    </div>
  );
}
