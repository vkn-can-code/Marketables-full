import React, { useState } from 'react';
import { Folder, Play, Lock, ChevronDown, ChevronRight, CheckCircle2, Circle } from 'lucide-react';
import { Link } from 'react-router-dom';

interface StudentModuleTreeProps {
  module: any;
  depth?: number;
  programId?: string;
  subscriptionStatus?: string;
}

export default function StudentModuleTree({ module, depth = 0, programId, subscriptionStatus = 'NONE' }: StudentModuleTreeProps) {
  const [isExpanded, setIsExpanded] = useState(depth === 0);
  const marginLeft = depth * 16; 
  const totalVideos = module.videos?.length || 0;
  const completedVideos = module.videos?.filter((v: any) => v.isCompleted).length || 0;
  const progressPercent = totalVideos > 0 ? Math.round((completedVideos / totalVideos) * 100) : 0;

  return (
    <div className="flex flex-col w-full" style={{ marginLeft: `${marginLeft}px` }}>
      <div className="border-b border-gray-100 last:border-0 py-4 group transition-all">
        
        {/* Module Header */}
        <div 
          className="flex justify-between items-center cursor-pointer transition-colors" 
          onClick={() => setIsExpanded(!isExpanded)}
        >
          <div className="flex items-center gap-3 md:gap-4 flex-1 min-w-0">
            <div className="w-10 h-10 bg-blue-50 text-blue-600 rounded-xl flex items-center justify-center flex-shrink-0">
              <Folder className="w-5 h-5 fill-current" />
            </div>
            <div className="flex-1 min-w-0 pr-2">
              <p className="text-gray-900 font-bold text-sm md:text-[15px] truncate">{module.title}</p>
              <div className="flex items-center gap-2 md:gap-4 mt-1">
                <p className="text-[11px] md:text-xs text-gray-500 font-medium whitespace-nowrap">
                  {module.children?.length ? `${module.children.length} Sub-modules` : `${totalVideos} Videos`}
                </p>
                {/* Progress bar line */}
                <div className="hidden sm:block w-20 h-1 bg-gray-100 rounded-full overflow-hidden flex-shrink-0">
                   <div className="h-full bg-blue-600 rounded-full" style={{ width: `${progressPercent}%` }}></div>
                </div>
              </div>
            </div>
          </div>
          <div className="flex items-center gap-6">
            <span className="text-[13px] font-bold text-[#0B2564]">{progressPercent}%</span>
            <div className="text-gray-400">
              {isExpanded ? <ChevronDown className="w-4 h-4" /> : <ChevronRight className="w-4 h-4" />}
            </div>
          </div>
        </div>

        {/* Module Contents */}
        {isExpanded && (
          <div className="mt-4 space-y-1">
            {/* Render Videos */}
            {module.videos && module.videos.length > 0 && (
              <div className="space-y-1">
                {module.videos.map((video: any, index: number) => {
                  const isCompleted = video.isCompleted;
                  return (
                    <div key={video.id}>
                      {video.isAccessible ? (
                        <Link 
                          to={`/student/video/${video.id}`}
                          onClick={() => {
                            if (programId) localStorage.setItem(`last_played_video_${programId}`, video.id);
                            localStorage.setItem('last_played_video_global', video.id);
                          }}
                          className="flex items-start justify-between py-2.5 rounded-xl hover:bg-gray-50 transition-all group/video px-2 -mx-2"
                        >
                          <div className="flex items-start gap-3 md:gap-4 ml-1 flex-1 min-w-0">
                            <div className="w-8 h-8 rounded-full bg-blue-50 flex items-center justify-center text-blue-600 group-hover/video:bg-blue-600 group-hover/video:text-white transition-colors flex-shrink-0 mt-0.5">
                              <Play className="w-3.5 h-3.5 ml-0.5 fill-current" />
                            </div>
                            <div className="flex-1 min-w-0 pr-2">
                              <p className="font-semibold text-sm text-gray-900 group-hover/video:text-blue-600 transition-colors leading-tight line-clamp-2">
                                {index + 1}. {video.title}
                              </p>
                              {video.duration && (
                                <p className="text-[11px] text-gray-400 mt-1 font-medium">{video.duration}</p>
                              )}
                            </div>
                          </div>
                          <div className="flex items-center mt-1 pr-1 flex-shrink-0">
                            {isCompleted ? (
                              <CheckCircle2 className="w-5 h-5 text-green-500 fill-green-500/20" />
                            ) : (
                              <Circle className="w-5 h-5 text-gray-300 group-hover/video:text-blue-300 transition-colors" />
                            )}
                          </div>
                        </Link>
                      ) : (
                        <div className="flex items-start justify-between p-3 rounded-xl opacity-60 cursor-not-allowed px-2 -mx-2">
                          <div className="flex items-start gap-5 ml-1">
                            <div className="w-8 h-8 rounded-full bg-gray-100 flex items-center justify-center text-gray-400 shrink-0 mt-0.5">
                              <Lock className="w-3.5 h-3.5" />
                            </div>
                            <div>
                              <p className="font-semibold text-sm text-gray-500 leading-tight">{index + 1}. {video.title}</p>
                              <p className="text-xs text-red-400 mt-1 font-medium">Locked</p>
                            </div>
                          </div>
                        </div>
                      )}
                    </div>
                  );
                })}
              </div>
            )}

            {/* Recursively Render Sub-Modules */}
            {module.children && module.children.length > 0 && (
              <div className="space-y-0">
                {module.children.map((child: any) => (
                  <StudentModuleTree 
                    key={child.id} 
                    module={child} 
                    depth={depth + 1}
                    programId={programId}
                    subscriptionStatus={subscriptionStatus}
                  />
                ))}
              </div>
            )}
            
            {/* Empty State */}
            {(!module.videos || module.videos.length === 0) && (!module.children || module.children.length === 0) && (
               <p className="text-xs text-gray-500 italic p-2">This module is empty.</p>
            )}

            {/* Lock / Expiry Banners */}
            {depth === 0 && subscriptionStatus === 'NONE' && (
              <div className="mt-4 bg-gray-50 border border-gray-200 rounded-xl p-6 text-center">
                <Lock className="w-8 h-8 text-gray-400 mx-auto mb-3" />
                <h4 className="font-bold text-gray-900 mb-1">🔒 Access Restricted</h4>
                <p className="text-sm text-gray-500">You don't have access to this program. Please contact your administrator to get access.</p>
              </div>
            )}

            {depth === 0 && subscriptionStatus === 'EXPIRED' && (
              <div className="mt-4 bg-red-50 border border-red-100 rounded-xl p-6 text-center">
                <Lock className="w-8 h-8 text-red-400 mx-auto mb-3" />
                <h4 className="font-bold text-red-900 mb-1">Status: Expired</h4>
                <p className="text-sm text-red-700 mb-4">Your access to this program has expired.</p>
                <div className="pt-4 border-t border-red-200">
                  <p className="text-sm font-bold text-red-900 mb-3">Need access again? Contact Support</p>
                  <div className="flex justify-center gap-4">
                    <a href="tel:+918281805300" className="bg-white border border-red-200 text-red-600 font-bold py-2 px-4 rounded-lg hover:bg-red-50 transition-colors text-sm">
                      Call Support
                    </a>
                    <a href="https://wa.me/918281805300" target="_blank" rel="noopener noreferrer" className="bg-[#25D366] text-white font-bold py-2 px-4 rounded-lg hover:bg-[#1ebd5a] transition-colors text-sm">
                      WhatsApp Support
                    </a>
                  </div>
                </div>
              </div>
            )}
          </div>
        )}
      </div>
    </div>
  );
}
