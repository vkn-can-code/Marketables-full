import React, { useEffect, useState } from 'react';
import MobileVideoPlayerView from './MobileVideoPlayerView';
import DesktopVideoPlayerView from './DesktopVideoPlayerView';

export default function VideoPlayerView() {
  const [isMobile, setIsMobile] = useState(window.innerWidth < 1024);

  useEffect(() => {
    const handleResize = () => {
      setIsMobile(window.innerWidth < 1024);
    };
    window.addEventListener('resize', handleResize);
    return () => window.removeEventListener('resize', handleResize);
  }, []);

  return isMobile ? <MobileVideoPlayerView /> : <DesktopVideoPlayerView />;
}
