import React, { useEffect, useState } from 'react';
import MobileDashboard from './MobileDashboard';
import DesktopDashboard from './DesktopDashboard';

export default function Dashboard() {
  const [isMobile, setIsMobile] = useState(window.innerWidth < 1024);

  useEffect(() => {
    const handleResize = () => {
      setIsMobile(window.innerWidth < 1024);
    };
    window.addEventListener('resize', handleResize);
    return () => window.removeEventListener('resize', handleResize);
  }, []);

  return isMobile ? <MobileDashboard /> : <DesktopDashboard />;
}
