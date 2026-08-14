import React, { useEffect, useState } from 'react';
import { createPortal } from 'react-dom';
import type { ReactNode } from 'react';
import { X } from 'lucide-react';

interface ModalProps {
  isOpen: boolean;
  onClose: () => void;
  title: string;
  children: ReactNode;
}

export default function Modal({ isOpen, onClose, title, children }: ModalProps) {
  const [mounted, setMounted] = useState(false);

  useEffect(() => {
    setMounted(true);
  }, []);

  if (!isOpen || !mounted) return null;

  const modalContent = (
    <div 
      className="fixed inset-0 flex items-center justify-center p-4 sm:p-6"
      style={{ zIndex: 99999 }}
    >
      {/* Full-screen backdrop */}
      <div 
        className="fixed inset-0 bg-[#0B1628]/40 backdrop-blur-md transition-opacity duration-300"
        style={{ zIndex: 99999 }}
        onClick={onClose}
      />

      {/* Modal panel */}
      <div 
        className="relative w-full max-w-lg bg-white rounded-3xl shadow-[0_20px_50px_rgba(11,22,40,0.15)] overflow-hidden animate-scale-in border border-white/50"
        style={{ zIndex: 100000 }}
      >
        {/* Top gradient accent */}
        <div className="h-1.5 bg-[#0B57D0]" />
        
        {/* Header */}
        <div className="px-6 py-5 flex justify-between items-center border-b border-gray-100 bg-white">
          <h3 className="text-[20px] font-extrabold text-[#111111] tracking-tight">{title}</h3>
          <button 
            onClick={onClose}
            className="w-10 h-10 rounded-xl bg-white hover:bg-red-50 border border-gray-100 flex items-center justify-center text-gray-400 hover:text-red-500 transition-all duration-300 shadow-sm hover:scale-105"
          >
            <X className="w-5 h-5" />
          </button>
        </div>
        
        {/* Content - scrollable */}
        <div className="px-6 py-5 overflow-y-auto max-h-[70vh]">
          {children}
        </div>
      </div>
    </div>
  );

  return createPortal(modalContent, document.body);
}
