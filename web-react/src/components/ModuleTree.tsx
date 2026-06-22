import React, { useState } from 'react';
import { PlayCircle, Edit2, Trash2, Video, FileVideo, PlusCircle, Folder, Plus } from 'lucide-react';

interface ModuleTreeProps {
  module: any;
  courseId: string;
  onAddSubModule: (parentId: string, courseId: string) => void;
  onAddVideo: (moduleId: string) => void;
  onDeleteModule: (moduleId: string) => void;
  onDeleteVideo: (videoId: string) => void;
  depth?: number;
}

export default function ModuleTree({ module, courseId, onAddSubModule, onAddVideo, onDeleteModule, onDeleteVideo, depth = 0 }: ModuleTreeProps) {
  const [isExpanded, setIsExpanded] = useState(true);
  const marginLeft = depth * 16; // 1rem indent per level

  return (
    <div className="flex flex-col gap-2 w-full mt-2" style={{ marginLeft: `${marginLeft}px` }}>
      <div className="bg-white/5 border border-white/10 p-4 rounded-xl flex flex-col gap-3 group transition-all">
        <div className="flex justify-between items-start cursor-pointer" onClick={() => setIsExpanded(!isExpanded)}>
          <div className="flex items-center gap-3">
            {module.children && module.children.length > 0 ? (
              <Folder className="w-5 h-5 text-[#E2F835]" />
            ) : (
              <PlayCircle className="w-5 h-5 text-[#E2F835]" />
            )}
            <div>
              <p className="text-white font-bold">{module.title}</p>
              <p className="text-xs text-gray-400 mt-0.5">
                {module.children?.length ? `${module.children.length} Sub-folders` : `${module.videos?.length || 0} Videos`}
              </p>
            </div>
          </div>
          <div className="flex gap-2">
            <button 
              onClick={(e) => { e.stopPropagation(); onAddSubModule(module.id, courseId); }}
              className="p-1.5 text-gray-400 hover:text-[#E2F835] hover:bg-[#E2F835]/10 rounded-lg transition-colors"
              title="Add Sub-Folder"
            >
              <Plus className="w-4 h-4" />
            </button>
            <button className="p-1.5 text-gray-400 hover:text-blue-400 hover:bg-blue-400/10 rounded-lg transition-colors">
              <Edit2 className="w-4 h-4" />
            </button>
            <button 
              onClick={(e) => { e.stopPropagation(); onDeleteModule(module.id); }}
              className="p-1.5 text-gray-400 hover:text-red-400 hover:bg-red-400/10 rounded-lg transition-colors"
            >
              <Trash2 className="w-4 h-4" />
            </button>
          </div>
        </div>

        {isExpanded && (
          <div className="pl-2 border-l-2 border-white/5">
            {/* Render Videos */}
            <div className="space-y-2 mt-2">
              {module.videos?.map((vid: any) => (
                <div key={vid.id} className="flex items-center justify-between bg-black/40 p-2 rounded-lg text-sm border border-white/5">
                  <div className="flex items-center gap-2">
                    {vid.videoType === 'YOUTUBE' ? <Video className="w-3 h-3 text-red-400"/> : <FileVideo className="w-3 h-3 text-orange-400"/>}
                    <span className="text-gray-300 truncate w-32">{vid.title}</span>
                  </div>
                  <div className="flex items-center gap-4">
                    <span className="text-xs text-gray-500">{new Date(vid.scheduledDate || vid.createdAt || new Date()).toLocaleDateString()}</span>
                    <button 
                      onClick={(e) => { e.stopPropagation(); onDeleteVideo(vid.id); }}
                      className="p-1 text-gray-500 hover:text-red-400 transition-colors"
                    >
                      <Trash2 className="w-3 h-3" />
                    </button>
                  </div>
                </div>
              ))}
            </div>

            <div className="flex gap-2 mt-3">
              <button 
                onClick={(e) => { e.stopPropagation(); onAddVideo(module.id); }}
                className="flex-1 py-2 border border-dashed border-white/20 text-gray-400 hover:text-[#E2F835] hover:border-[#E2F835]/50 hover:bg-[#E2F835]/10 rounded-lg text-xs font-semibold flex items-center justify-center gap-2 transition-all"
              >
                <PlusCircle className="w-3 h-3" /> Add Video
              </button>
              <button 
                onClick={(e) => { e.stopPropagation(); onAddSubModule(module.id, courseId); }}
                className="flex-1 py-2 border border-dashed border-white/20 text-gray-400 hover:text-[#E2F835] hover:border-[#E2F835]/50 hover:bg-[#E2F835]/10 rounded-lg text-xs font-semibold flex items-center justify-center gap-2 transition-all"
              >
                <Folder className="w-3 h-3" /> Add Folder
              </button>
            </div>

            {/* Recursively Render Sub-Modules (Children) */}
            {module.children && module.children.map((child: any) => (
              <ModuleTree 
                key={child.id} 
                module={child} 
                courseId={courseId} 
                onAddSubModule={onAddSubModule} 
                onAddVideo={onAddVideo} 
                onDeleteModule={onDeleteModule}
                onDeleteVideo={onDeleteVideo}
                depth={depth + 1} 
              />
            ))}
          </div>
        )}
      </div>
    </div>
  );
}
