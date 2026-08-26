import React, { useState, useEffect } from 'react';
import { ArrowUp, ArrowDown, Save, Edit3, HelpCircle } from 'lucide-react';
import Modal from './Modal';
import { Toast, ThemedAlert } from '../utils/alert';
import { adminApi } from '../services/api';

interface ModuleEditModalProps {
  isOpen: boolean;
  onClose: () => void;
  module: any;
  onRefresh: () => void;
}

export default function ModuleEditModal({ isOpen, onClose, module, onRefresh }: ModuleEditModalProps) {
  const [videos, setVideos] = useState<any[]>([]);
  const [editingId, setEditingId] = useState<string | null>(null);
  const [editTitle, setEditTitle] = useState('');

  useEffect(() => {
    if (module && module.videos) {
      // Sort by orderIndex
      setVideos([...module.videos].sort((a, b) => a.orderIndex - b.orderIndex));
    }
  }, [module]);

  const moveUp = (index: number) => {
    if (index === 0) return;
    const newVideos = [...videos];
    const temp = newVideos[index - 1];
    newVideos[index - 1] = newVideos[index];
    newVideos[index] = temp;
    setVideos(newVideos);
  };

  const moveDown = (index: number) => {
    if (index === videos.length - 1) return;
    const newVideos = [...videos];
    const temp = newVideos[index + 1];
    newVideos[index + 1] = newVideos[index];
    newVideos[index] = temp;
    setVideos(newVideos);
  };

  const handleSaveOrder = async () => {
    try {
      const orderData = videos.map((v, idx) => ({ id: v.id, orderIndex: idx }));
      await adminApi.reorderVideos(module.id, orderData);
      onRefresh();
      onClose();
      Toast.fire({ icon: 'success', title: "Order saved successfully" });
    } catch (e) {
      Toast.fire({ icon: 'error', title: "Failed to save order" });
    }
  };

  const handleSaveTitle = async (id: string) => {
    try {
      await adminApi.editVideo(id, editTitle);
      setVideos(videos.map(v => v.id === id ? { ...v, title: editTitle } : v));
      setEditingId(null);
      onRefresh();
      Toast.fire({ icon: 'success', title: "Title updated successfully" });
    } catch (e) {
      Toast.fire({ icon: 'error', title: "Failed to update title" });
    }
  };

  if (!module) return null;

  return (
    <Modal isOpen={isOpen} onClose={onClose} title={`Editing: ${module.title}`}>
      <div className="space-y-4 max-h-[60vh] overflow-y-auto pr-2">
        {videos.length === 0 && (
          <p className="text-gray-500 text-center py-4">No videos in this module yet.</p>
        )}

        {videos.map((video, index) => (
          <div key={video.id} className="bg-[#111111] border border-white/10 rounded-xl p-4 flex flex-col gap-3">
            <div className="flex justify-between items-center">
              <div className="flex items-center gap-3">
                <div className="flex flex-col">
                  <button onClick={() => moveUp(index)} disabled={index === 0} className="text-gray-500 hover:text-white disabled:opacity-30">
                    <ArrowUp className="w-4 h-4" />
                  </button>
                  <button onClick={() => moveDown(index)} disabled={index === videos.length - 1} className="text-gray-500 hover:text-white disabled:opacity-30">
                    <ArrowDown className="w-4 h-4" />
                  </button>
                </div>
                
                {editingId === video.id ? (
                  <div className="flex items-center gap-2">
                    <input 
                      autoFocus
                      value={editTitle}
                      onChange={(e) => setEditTitle(e.target.value)}
                      className="bg-[#161616] border border-[#E2F835] text-white px-2 py-1 rounded text-sm outline-none w-48"
                    />
                    <button onClick={() => handleSaveTitle(video.id)} className="text-[#E2F835]"><Save className="w-4 h-4"/></button>
                  </div>
                ) : (
                  <span className="text-white font-medium">{index + 1}. {video.title}</span>
                )}
              </div>

              {editingId !== video.id && (
                <button 
                  onClick={() => { setEditingId(video.id); setEditTitle(video.title); }}
                  className="text-gray-500 hover:text-white"
                >
                  <Edit3 className="w-4 h-4" />
                </button>
              )}
            </div>

            <div className="bg-white/5 rounded-lg p-3 flex justify-between items-center border border-white/5">
              <span className="text-xs text-gray-400">
                {video.quizzes && video.quizzes.length > 0 ? "Quiz Attached" : "No Quiz"}
              </span>
              <button 
                onClick={() => {
                  // In a real flow, this could open the quiz management directly or copy the video ID.
                  // For now, we copy the Video ID so they can paste it into Quiz Management
                  navigator.clipboard.writeText(video.id);
                  Toast.fire({ icon: 'success', title: "Video ID copied! Go to Quiz Management to attach a quiz." });
                }}
                className="flex items-center gap-1 text-xs text-[#E2F835] hover:text-[#c9dc2e] bg-[#E2F835]/10 px-2 py-1 rounded"
              >
                <HelpCircle className="w-3 h-3" /> Copy Video ID for Quiz
              </button>
            </div>
          </div>
        ))}
      </div>

      <div className="flex gap-3 pt-6 border-t border-white/10 mt-4">
        <button
          onClick={onClose}
          className="flex-1 px-4 py-3 border border-white/10 rounded-xl text-gray-400 hover:text-white hover:bg-white/5 transition-all font-medium"
        >
          Cancel
        </button>
        <button
          onClick={handleSaveOrder}
          className="flex-1 px-4 py-3 bg-[#E2F835] text-[#111111] rounded-xl hover:bg-[#d0e52b] transition-all font-bold"
        >
          Save Order
        </button>
      </div>
    </Modal>
  );
}
