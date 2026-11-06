import React, { useState, useEffect } from 'react';
import { 
  PlayCircle, Edit2, Trash2, Video, FileVideo, PlusCircle, Folder, Plus, 
  Eye, EyeOff, ChevronDown, ChevronRight, CheckCircle2, GripVertical, 
  ArrowUp, ArrowDown, ArrowUpDown 
} from 'lucide-react';
import { adminApi } from '../services/api';
import { Toast } from '../utils/alert';

interface ModuleTreeProps {
  module: any;
  programId: string;
  onAddSubModule: (parentId: string, programId: string) => void;
  onAddVideo: (moduleId: string) => void;
  onDeleteModule: (moduleId: string) => void;
  onDeleteVideo: (videoId: string) => void;
  onEditModule?: (moduleId: string, currentTitle: string) => void;
  onToggleModulePublish?: (moduleId: string, isPublished: boolean) => void;
  onToggleVideoPublish?: (videoId: string, isPublished: boolean) => void;
  onWatchVideo?: (videoId: string) => void;
  onReorderVideos?: (moduleId: string, newVideos: any[]) => void;
  depth?: number;
}

export default function ModuleTree({ 
  module, 
  programId, 
  onAddSubModule, 
  onAddVideo, 
  onDeleteModule, 
  onDeleteVideo, 
  onEditModule,
  onToggleModulePublish,
  onToggleVideoPublish,
  onWatchVideo,
  onReorderVideos,
  depth = 0 
}: ModuleTreeProps) {
  const [isExpanded, setIsExpanded] = useState(true);
  const [videos, setVideos] = useState<any[]>(module.videos || []);
  const [draggedIndex, setDraggedIndex] = useState<number | null>(null);
  const [dragOverIndex, setDragOverIndex] = useState<number | null>(null);
  const [isSavingOrder, setIsSavingOrder] = useState(false);

  useEffect(() => {
    setVideos(module.videos || []);
  }, [module.videos]);

  const marginLeft = depth * 16; // 1rem indent per level

  const persistReorder = async (updatedVideos: any[]) => {
    setVideos(updatedVideos);
    onReorderVideos?.(module.id, updatedVideos);
    setIsSavingOrder(true);
    try {
      await adminApi.reorderVideos(
        module.id, 
        updatedVideos.map((v, idx) => ({ id: v.id, orderIndex: idx }))
      );
      Toast.fire({ icon: 'success', title: 'Video order saved' });
    } catch (error) {
      console.error('Failed to save video order:', error);
      Toast.fire({ icon: 'error', title: 'Failed to save video order' });
      // Revert to original
      setVideos(module.videos || []);
      onReorderVideos?.(module.id, module.videos || []);
    } finally {
      setIsSavingOrder(false);
    }
  };

  const handleDragStart = (e: React.DragEvent, index: number) => {
    setDraggedIndex(index);
    e.dataTransfer.effectAllowed = 'move';
    e.dataTransfer.setData('text/plain', `${index}`);
  };

  const handleDragOver = (e: React.DragEvent, index: number) => {
    e.preventDefault();
    e.dataTransfer.dropEffect = 'move';
    if (dragOverIndex !== index) {
      setDragOverIndex(index);
    }
  };

  const handleDragLeave = (_e: React.DragEvent, index: number) => {
    if (dragOverIndex === index) {
      setDragOverIndex(null);
    }
  };

  const handleDrop = (e: React.DragEvent, dropIndex: number) => {
    e.preventDefault();
    if (draggedIndex === null || draggedIndex === dropIndex) {
      setDraggedIndex(null);
      setDragOverIndex(null);
      return;
    }

    const updated = [...videos];
    const [moved] = updated.splice(draggedIndex, 1);
    updated.splice(dropIndex, 0, moved);

    setDraggedIndex(null);
    setDragOverIndex(null);
    persistReorder(updated);
  };

  const handleDragEnd = () => {
    setDraggedIndex(null);
    setDragOverIndex(null);
  };

  const handleMoveStep = (index: number, direction: -1 | 1, e: React.MouseEvent) => {
    e.stopPropagation();
    const targetIndex = index + direction;
    if (targetIndex < 0 || targetIndex >= videos.length) return;

    const updated = [...videos];
    const item = updated[index];
    updated[index] = updated[targetIndex];
    updated[targetIndex] = item;

    persistReorder(updated);
  };

  const handleSortByDate = (e: React.MouseEvent) => {
    e.stopPropagation();
    if (videos.length <= 1) return;

    const updated = [...videos].sort((a, b) => {
      const timeA = a.scheduledDate ? new Date(a.scheduledDate).getTime() : 0;
      const timeB = b.scheduledDate ? new Date(b.scheduledDate).getTime() : 0;
      return timeA - timeB;
    });

    persistReorder(updated);
    Toast.fire({ icon: 'success', title: 'Videos sorted by scheduled date' });
  };

  return (
    <div className="flex flex-col w-full" style={{ marginLeft: depth > 0 ? `${marginLeft}px` : '0px', marginTop: depth > 0 ? '0.5rem' : '0' }}>
      <div className={`transition-all duration-300 ${depth === 0 ? 'border-b border-gray-100 last:border-0' : ''} ${!module.isPublished ? 'opacity-60 grayscale-[50%]' : ''}`}>
        
        {/* Accordion Header */}
        <div 
          className={`flex justify-between items-center py-4 cursor-pointer transition-colors group/header ${isExpanded ? '' : 'hover:bg-gray-50/50'}`} 
          onClick={() => setIsExpanded(!isExpanded)}
        >
          <div className="flex items-center gap-3 flex-1 min-w-0">
            <Folder className="w-5 h-5 text-brand-primary flex-shrink-0" fill="currentColor" />
            <div className="flex-1 min-w-0 pr-4 flex items-center gap-3">
              <p className="text-sm font-bold text-brand-secondary truncate">{module.title}</p>
              <p className="text-[12px] font-medium text-gray-400">
                {module.children?.length ? `${module.children.length} Sub-folders` : `${videos.length} Videos`}
              </p>
            </div>
          </div>
          
          <div className="flex items-center gap-2">
            <div className="flex gap-1 mr-4 opacity-0 group-hover/header:opacity-100 transition-opacity md:opacity-100">
              <button 
                onClick={(e) => { e.stopPropagation(); onToggleModulePublish?.(module.id, !module.isPublished); }}
                className={`p-1.5 rounded-lg transition-colors ${module.isPublished ? 'text-brand-primary hover:bg-brand-blue-light' : 'text-gray-400 hover:text-gray-600 hover:bg-gray-100'}`}
                title={module.isPublished ? "Unpublish Module" : "Publish Module"}
              >
                {module.isPublished ? <Eye className="w-4 h-4" /> : <EyeOff className="w-4 h-4" />}
              </button>
              <button 
                onClick={(e) => { e.stopPropagation(); onAddSubModule(module.id, programId); }}
                className="p-1.5 text-gray-400 hover:text-brand-primary hover:bg-brand-blue-light rounded-lg transition-colors"
                title="Add Sub-Folder"
              >
                <Plus className="w-4 h-4" />
              </button>
              <button 
                onClick={(e) => { e.stopPropagation(); onEditModule?.(module.id, module.title); }}
                className="p-1.5 text-gray-400 hover:text-brand-secondary hover:bg-brand-blue-light rounded-lg transition-colors"
              >
                <Edit2 className="w-4 h-4" />
              </button>
              <button 
                onClick={(e) => { e.stopPropagation(); onDeleteModule(module.id); }}
                className="p-1.5 text-gray-400 hover:text-red-500 hover:bg-red-50 rounded-lg transition-colors"
              >
                <Trash2 className="w-4 h-4" />
              </button>
            </div>
            <div className={`text-gray-400 transition-transform duration-300 ${isExpanded ? 'rotate-180' : ''}`}>
              <ChevronDown className="w-5 h-5" />
            </div>
          </div>
        </div>

        {/* Accordion Content */}
        <div className={`transition-all duration-300 overflow-hidden ${isExpanded ? 'max-h-[5000px] opacity-100' : 'max-h-0 opacity-0'}`}>
          <div className="pb-4 pl-4 border-l-2 border-gray-100 ml-2.5">
            
            {/* Render Videos with Drag and Drop Reordering */}
            <div className="space-y-1 relative">
              {videos.map((vid: any, index: number) => {
                const isDragging = draggedIndex === index;
                const isOver = dragOverIndex === index && draggedIndex !== index;

                return (
                  <div 
                    key={vid.id}
                    draggable
                    onDragStart={(e) => handleDragStart(e, index)}
                    onDragOver={(e) => handleDragOver(e, index)}
                    onDragLeave={(e) => handleDragLeave(e, index)}
                    onDrop={(e) => handleDrop(e, index)}
                    onDragEnd={handleDragEnd}
                    onClick={() => {
                      if (draggedIndex === null) {
                        onWatchVideo?.(vid.id);
                      }
                    }}
                    className={`group/video flex items-center justify-between py-2.5 px-3 rounded-xl transition-all cursor-pointer border ${
                      isDragging 
                        ? 'opacity-40 bg-blue-50 border-dashed border-brand-primary scale-[0.99]' 
                        : isOver 
                          ? 'border-brand-primary bg-blue-50/80 shadow-md ring-2 ring-brand-primary/30' 
                          : 'border-transparent hover:bg-gray-50/90'
                    } ${!vid.isPublished ? 'opacity-50 grayscale' : ''}`}
                  >
                    <div className="flex items-center gap-2 flex-1 min-w-0">
                      {/* Drag Handle */}
                      <div 
                        className="cursor-grab active:cursor-grabbing p-1 text-gray-300 hover:text-gray-600 rounded transition-colors group-hover/video:text-gray-500 shrink-0 select-none"
                        title="Drag to arrange order"
                        onClick={(e) => e.stopPropagation()}
                      >
                        <GripVertical className="w-4 h-4" />
                      </div>

                      <PlayCircle className="w-5 h-5 text-brand-primary flex-shrink-0" />
                      
                      <div className="flex-1 min-w-0 pr-4 flex items-center gap-2 flex-wrap">
                        <span className="text-sm font-semibold text-brand-secondary truncate block group-hover/video:text-brand-primary transition-colors">
                          {index + 1}. {vid.title}
                        </span>
                        {vid.isExpired ? (
                          <span className="inline-flex items-center gap-1 px-2 py-0.5 text-[10px] font-bold rounded-full bg-amber-100 text-amber-800 border border-amber-300">
                            <EyeOff className="w-3 h-3 text-amber-600" />
                            Expired ({vid.daysPast || 0}d ago)
                          </span>
                        ) : (
                          vid.daysRemaining !== undefined && (
                            <span className="inline-flex items-center gap-1 px-1.5 py-0.5 text-[10px] font-medium rounded-full bg-emerald-50 text-emerald-700 border border-emerald-200">
                              {vid.daysRemaining}d left
                            </span>
                          )
                        )}
                        {!vid.isPublished && !vid.isExpired && (
                          <span className="inline-flex items-center gap-1 px-2 py-0.5 text-[10px] font-bold rounded-full bg-gray-100 text-gray-600 border border-gray-300">
                            Hidden
                          </span>
                        )}
                        <span className="text-[11px] font-medium text-gray-400 block">
                          {new Date(vid.scheduledDate || vid.createdAt || new Date()).toLocaleDateString()}
                        </span>
                      </div>
                    </div>
                    
                    <div className="flex items-center gap-1.5 flex-shrink-0">
                      {vid.isPublished ? (
                         <CheckCircle2 className="w-5 h-5 text-green-500 mr-2" />
                      ) : (
                         <div className="w-5 h-5 rounded-full border-2 border-gray-300 mr-2"></div>
                      )}
                      
                      {/* Step Reorder & Action Buttons */}
                      <div className="flex items-center gap-0.5 opacity-0 group-hover/video:opacity-100 transition-opacity">
                        <button 
                          onClick={(e) => handleMoveStep(index, -1, e)}
                          disabled={index === 0}
                          className="p-1 rounded text-gray-400 hover:text-brand-primary hover:bg-gray-100 disabled:opacity-20 disabled:hover:text-gray-400 transition-colors"
                          title="Move up"
                        >
                          <ArrowUp className="w-3.5 h-3.5" />
                        </button>
                        <button 
                          onClick={(e) => handleMoveStep(index, 1, e)}
                          disabled={index === videos.length - 1}
                          className="p-1 rounded text-gray-400 hover:text-brand-primary hover:bg-gray-100 disabled:opacity-20 disabled:hover:text-gray-400 transition-colors"
                          title="Move down"
                        >
                          <ArrowDown className="w-3.5 h-3.5" />
                        </button>
                        <button 
                          onClick={(e) => { e.stopPropagation(); onToggleVideoPublish?.(vid.id, !vid.isPublished); }}
                          className={`p-1.5 rounded-lg transition-colors ${vid.isPublished ? 'text-brand-primary hover:bg-brand-blue-light' : 'text-gray-400 hover:text-gray-600 hover:bg-gray-100'}`}
                          title={vid.isPublished ? "Unpublish Video" : "Publish Video"}
                        >
                          {vid.isPublished ? <Eye className="w-4 h-4" /> : <EyeOff className="w-4 h-4" />}
                        </button>
                        <button 
                          onClick={(e) => { e.stopPropagation(); onDeleteVideo(vid.id); }}
                          className="p-1.5 text-gray-400 hover:text-red-500 hover:bg-red-50 rounded-lg transition-colors"
                        >
                          <Trash2 className="w-4 h-4" />
                        </button>
                      </div>
                    </div>
                  </div>
                );
              })}
            </div>

            {/* Bottom Actions for Module */}
            <div className="flex items-center gap-4 mt-3 pl-3 flex-wrap">
              <button 
                onClick={(e) => { e.stopPropagation(); onAddVideo(module.id); }}
                className="text-brand-primary hover:text-blue-700 text-sm font-bold flex items-center gap-1.5 transition-colors"
              >
                <PlusCircle className="w-4 h-4" /> Add Video
              </button>
              <button 
                onClick={(e) => { e.stopPropagation(); onAddSubModule(module.id, programId); }}
                className="text-brand-primary hover:text-blue-700 text-sm font-bold flex items-center gap-1.5 transition-colors"
              >
                <Folder className="w-4 h-4" /> Add Sub-Folder
              </button>
              {videos.length > 1 && (
                <button 
                  onClick={handleSortByDate}
                  className="text-gray-400 hover:text-brand-primary text-xs font-semibold flex items-center gap-1 transition-colors px-2 py-1 rounded hover:bg-gray-100"
                  title="Sort videos in this module by scheduled date"
                >
                  <ArrowUpDown className="w-3.5 h-3.5" /> Sort by Date
                </button>
              )}
            </div>

            {/* Recursively Render Sub-Modules (Children) */}
            {module.children && module.children.length > 0 && (
              <div className="mt-4 border-l-2 border-gray-100 pl-4">
                {module.children.map((child: any) => (
                  <ModuleTree 
                    key={child.id} 
                    module={child} 
                    programId={programId} 
                    onAddSubModule={onAddSubModule} 
                    onAddVideo={onAddVideo} 
                    onDeleteModule={onDeleteModule}
                    onDeleteVideo={onDeleteVideo}
                    onEditModule={onEditModule}
                    onToggleModulePublish={onToggleModulePublish}
                    onToggleVideoPublish={onToggleVideoPublish}
                    onWatchVideo={onWatchVideo}
                    onReorderVideos={onReorderVideos}
                    depth={depth + 1} 
                  />
                ))}
              </div>
            )}
          </div>
        </div>
      </div>
    </div>
  );
}
