import React, { useEffect, useState } from 'react';
import MobileCourseView from './MobileCourseView';
import DesktopCourseView from './DesktopCourseView';

export default function CourseView() {
  const [isMobile, setIsMobile] = useState(window.innerWidth < 1024);

  useEffect(() => {
    const handleResize = () => {
      setIsMobile(window.innerWidth < 1024);
    };
    window.addEventListener('resize', handleResize);
    return () => window.removeEventListener('resize', handleResize);
  }, []);

  return isMobile ? <MobileCourseView /> : <DesktopCourseView />;
}
