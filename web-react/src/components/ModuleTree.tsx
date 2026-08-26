import React, { useState } from 'react';
import { PlayCircle, Edit2, Trash2, Video, FileVideo, PlusCircle, Folder, Plus, Eye, EyeOff, ChevronDown, ChevronRight, CheckCircle2 } from 'lucide-react';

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
  depth = 0 
}: ModuleTreeProps) {
  const [isExpanded, setIsExpanded] = useState(true);
  const marginLeft = depth * 16; // 1rem indent per level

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
                {module.children?.length ? `${module.children.length} Sub-folders` : `${module.videos?.length || 0} Videos`}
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
            
            {/* Render Videos */}
            <div className="space-y-1">
              {module.videos?.map((vid: any, index: number) => (
                <div key={vid.id} 
                     onClick={() => onWatchVideo?.(vid.id)}
                     className={`group/video flex items-center justify-between py-2.5 px-3 rounded-lg hover:bg-gray-50 transition-all cursor-pointer ${!vid.isPublished ? 'opacity-50 grayscale' : ''}`}>
                  <div className="flex items-center gap-3 flex-1 min-w-0">
                    <PlayCircle className="w-5 h-5 text-brand-primary flex-shrink-0" />
                    <div className="flex-1 min-w-0 pr-4 flex items-baseline gap-3">
                      <span className="text-sm font-semibold text-brand-secondary truncate block group-hover/video:text-brand-primary transition-colors">
                        {index + 1}. {vid.title}
                      </span>
                      <span className="text-[11px] font-medium text-gray-400 mt-0.5 block">{new Date(vid.scheduledDate || vid.createdAt || new Date()).toLocaleDateString()}</span>
                    </div>
                  </div>
                  
                  <div className="flex items-center gap-2 flex-shrink-0">
                    {vid.isPublished ? (
                       <CheckCircle2 className="w-5 h-5 text-green-500 mr-2" />
                    ) : (
                       <div className="w-5 h-5 rounded-full border-2 border-gray-300 mr-2"></div>
                    )}
                    <div className="flex gap-1 opacity-0 group-hover/video:opacity-100 transition-opacity">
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
              ))}
            </div>

            <div className="flex gap-4 mt-3 pl-3">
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
