import React, { useEffect, useState } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { studentApi } from '../../services/api';
import { PlayCircle, Library } from 'lucide-react';

export default function StudentCourses() {
  const [courses, setCourses] = useState<any[]>([]);
  const [loading, setLoading] = useState(true);
  const navigate = useNavigate();

  useEffect(() => {
    studentApi.getPrograms()
      .then(data => {
        setCourses(data);
        setLoading(false);
        if (window.innerWidth < 1024 && data.length > 0) {
          const firstUnlocked = data.find((p: any) => !p.isLocked) || data[0];
          navigate(`/student/program/${firstUnlocked.id}`, { replace: true });
        }
      })
      .catch(err => {
        console.error('Failed to load courses', err);
        setLoading(false);
      });
  }, [navigate]);

  if (loading) {
    return <div className="p-8 flex justify-center items-center h-full"><div className="animate-spin rounded-full h-8 w-8 border-b-2 border-[#E2F835]"></div></div>;
  }

  return (
    <div className="max-w-7xl mx-auto p-8 space-y-8">
      <div>
        <h1 className="text-3xl font-black text-brand-secondary mb-2">My Courses</h1>
        <p className="text-gray-500">Access all your enrolled programs and modules.</p>
      </div>

      <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-6">
        {courses.length === 0 ? (
          <div className="col-span-full text-center py-16 bg-white border border-brand-border rounded-2xl">
            <Library className="w-12 h-12 text-gray-600 mx-auto mb-4" />
            <p className="text-gray-500 font-medium">No courses available right now.</p>
          </div>
        ) : (
          courses.map(course => (
            <Link 
              key={course.id} 
              to={`/student/program/${course.id}`}
              className="bg-white border border-brand-border hover:border-[#E2F835]/50 rounded-2xl p-6 transition-all group flex flex-col h-full"
            >
              <div className="w-12 h-12 bg-gray-50 border border-brand-border rounded-xl flex items-center justify-center mb-6 group-hover:bg-brand-primary/10 group-hover:border-brand-primary/30 transition-colors">
                <PlayCircle className="w-6 h-6 text-gray-500 group-hover:text-brand-primary transition-colors" />
              </div>
              
              <h3 className="text-xl font-bold text-brand-secondary mb-2 group-hover:text-brand-primary transition-colors">{course.title}</h3>
              <p className="text-sm text-gray-500 flex-1">{course.description || 'Dive into this structured curriculum and master the topics step by step.'}</p>
              
              <div className="mt-6 pt-6 border-t border-brand-border flex items-center justify-between">
                <span className="text-sm font-bold text-brand-primary">Start Learning</span>
                <span className="text-gray-500 group-hover:translate-x-1 transition-transform">→</span>
              </div>
            </Link>
          ))
        )}
      </div>
    </div>
  );
}
