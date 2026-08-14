import React, { useEffect, useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { Search, Filter, TrendingUp, Star, Layers, Loader2 } from 'lucide-react';
import { publicApi } from '../services/api';

export default function Catalog() {
  const navigate = useNavigate();
  const [courses, setCourses] = useState<any[]>([]);
  const [isLoading, setIsLoading] = useState(true);
  const [searchTerm, setSearchTerm] = useState('');
  
  // Filter states
  const [selectedTopics, setSelectedTopics] = useState<string[]>([]);
  const [selectedLevels, setSelectedLevels] = useState<string[]>([]);

  useEffect(() => {
    publicApi.getCourses()
      .then(data => setCourses(data))
      .catch(err => console.error("Failed to fetch courses", err))
      .finally(() => setIsLoading(false));
  }, []);

  const toggleFilter = (state: string[], setState: React.Dispatch<React.SetStateAction<string[]>>, value: string) => {
    if (state.includes(value)) {
      setState(state.filter(v => v !== value));
    } else {
      setState([...state, value]);
    }
  };

  const filteredCourses = courses.filter(course => {
    const matchesSearch = course.title.toLowerCase().includes(searchTerm.toLowerCase()) || 
                          (course.description || '').toLowerCase().includes(searchTerm.toLowerCase());
    const matchesTopic = selectedTopics.length === 0 || selectedTopics.includes(course.topic);
    const matchesLevel = selectedLevels.length === 0 || selectedLevels.includes(course.level);
    return matchesSearch && matchesTopic && matchesLevel;
  });

  return (
    <div className="bg-[#F0F2F5] min-h-screen flex flex-col">
      {/* Premium Search Header */}
      <div className="bg-gradient-to-br from-[#0B1628] via-[#0F1D35] to-[#162447] text-white py-16 px-6 lg:px-12 relative overflow-hidden">
        <div className="absolute top-0 right-0 w-96 h-96 bg-brand-primary/20 rounded-full blur-[100px] pointer-events-none animate-float"></div>
        <div className="max-w-7xl mx-auto relative z-10 animate-fade-in-up">
          <h1 className="text-4xl md:text-5xl font-black mb-6 tracking-tight">Explore our <span className="text-transparent bg-clip-text bg-gradient-to-r from-brand-primary to-blue-400">Course Catalog</span></h1>
          <div className="flex max-w-2xl bg-white/10 backdrop-blur-md rounded-2xl overflow-hidden border border-white/20 shadow-2xl p-1 focus-within:border-brand-primary/50 transition-colors">
            <div className="p-4 flex items-center justify-center">
              <Search className="text-blue-200" size={24} />
            </div>
            <input 
              type="text" 
              value={searchTerm}
              onChange={(e) => setSearchTerm(e.target.value)}
              placeholder="What do you want to learn today?"
              className="w-full py-4 px-2 text-white placeholder-blue-200/50 bg-transparent focus:outline-none text-lg"
            />
            <button className="bg-brand-primary px-8 font-bold text-white rounded-xl hover:bg-blue-600 transition-colors m-1">
              Search
            </button>
          </div>
        </div>
      </div>

      <div className="max-w-7xl mx-auto px-6 lg:px-12 py-12 flex flex-col md:flex-row gap-8 w-full animate-fade-in-up">
        {/* Filters Sidebar */}
        <div className="w-full md:w-64 flex-shrink-0">
          <div className="bg-white rounded-2xl p-6 border border-gray-100 shadow-sm sticky top-24">
            <div className="flex items-center gap-2 font-black text-lg mb-6 text-brand-secondary border-b border-gray-100 pb-4 uppercase tracking-wider">
              <Filter size={20} className="text-brand-primary" />
              Filters
            </div>

            <div className="mb-8">
              <h3 className="font-bold text-brand-secondary mb-4 text-sm uppercase tracking-wider text-gray-500">Topic</h3>
              <div className="space-y-3">
                {['Data Science', 'Business', 'Computer Science', 'Information Technology'].map(topic => (
                  <label key={topic} className="flex items-center gap-3 text-brand-secondary cursor-pointer hover:text-brand-primary transition-colors font-medium">
                    <input 
                      type="checkbox" 
                      checked={selectedTopics.includes(topic)}
                      onChange={() => toggleFilter(selectedTopics, setSelectedTopics, topic)}
                      className="w-4 h-4 rounded border-gray-300 text-brand-primary focus:ring-brand-primary transition-colors" 
                    />
                    {topic}
                  </label>
                ))}
              </div>
            </div>

            <div className="mb-4">
              <h3 className="font-bold text-brand-secondary mb-4 text-sm uppercase tracking-wider text-gray-500">Level</h3>
              <div className="space-y-3">
                {['Beginner', 'Intermediate', 'Advanced'].map(level => (
                  <label key={level} className="flex items-center gap-3 text-brand-secondary cursor-pointer hover:text-brand-primary transition-colors font-medium">
                    <input 
                      type="checkbox" 
                      checked={selectedLevels.includes(level)}
                      onChange={() => toggleFilter(selectedLevels, setSelectedLevels, level)}
                      className="w-4 h-4 rounded border-gray-300 text-brand-primary focus:ring-brand-primary transition-colors" 
                    />
                    {level}
                  </label>
                ))}
              </div>
            </div>
          </div>
        </div>

        {/* Results */}
        <div className="flex-1">
          <div className="mb-6 flex justify-between items-center bg-white p-4 rounded-xl border border-gray-100 shadow-sm">
            <h2 className="text-lg font-bold text-brand-secondary">{filteredCourses.length} results found</h2>
            <select className="border-none bg-brand-blue-light/50 rounded-lg px-4 py-2 text-sm font-bold text-brand-primary cursor-pointer focus:outline-none focus:ring-2 focus:ring-brand-primary/30 transition-all">
              <option>Most Popular</option>
              <option>Highest Rated</option>
              <option>Newest</option>
            </select>
          </div>

          {isLoading ? (
            <div className="flex flex-col items-center justify-center py-20 gap-4">
              <Loader2 className="w-10 h-10 text-brand-primary animate-spin" />
              <p className="text-gray-500 font-medium">Loading catalog...</p>
            </div>
          ) : filteredCourses.length === 0 ? (
            <div className="bg-white rounded-2xl border border-gray-100 shadow-sm py-20 flex flex-col items-center justify-center text-center">
              <div className="w-16 h-16 bg-gray-100 rounded-2xl flex items-center justify-center mb-4">
                <Search className="w-8 h-8 text-gray-300" />
              </div>
              <h3 className="text-xl font-bold text-brand-secondary mb-2">No courses found</h3>
              <p className="text-gray-500">Try adjusting your filters or search query.</p>
              <button 
                onClick={() => { setSearchTerm(''); setSelectedTopics([]); setSelectedLevels([]); }}
                className="mt-6 px-6 py-2.5 bg-brand-primary text-white font-bold rounded-xl hover:bg-blue-600 transition-colors"
              >
                Clear all filters
              </button>
            </div>
          ) : (
            <div className="grid lg:grid-cols-3 md:grid-cols-2 gap-6 animate-stagger">
              {filteredCourses.map((course) => (
                <div 
                  key={course.id} 
                  onClick={() => navigate(`/program/${course.id}`)} // Redirect to program page for now
                  className="bg-white border border-gray-100 rounded-2xl overflow-hidden hover:shadow-2xl hover:shadow-brand-primary/10 transition-all cursor-pointer flex flex-col group card-hover"
                >
                  <div className="h-44 bg-gradient-to-br from-brand-primary/10 to-blue-400/20 w-full relative overflow-hidden flex items-center justify-center">
                    {/* Placeholder for thumbnail */}
                    <div className="absolute inset-0 bg-[url('https://images.unsplash.com/photo-1516321318423-f06f85e504b3?q=80&w=1000&auto=format&fit=crop')] bg-cover bg-center opacity-30 mix-blend-overlay group-hover:scale-110 transition-transform duration-700"></div>
                    <Layers className="w-12 h-12 text-brand-primary relative z-10 opacity-50 group-hover:scale-110 transition-transform duration-500" />
                    
                    <div className="absolute top-3 right-3 bg-white/90 backdrop-blur-sm text-brand-secondary font-black px-3 py-1.5 rounded-lg text-xs shadow-sm">
                      ₹{course.price.toLocaleString()}
                    </div>
                  </div>
                  <div className="p-5 flex flex-col flex-1 relative">
                    <div className="absolute top-0 left-0 right-0 h-1 bg-gradient-to-r from-brand-primary to-blue-400 opacity-0 group-hover:opacity-100 transition-opacity"></div>
                    <div className="flex items-center gap-2 mb-3">
                      <div className="w-7 h-7 rounded-lg bg-brand-blue-light flex items-center justify-center group-hover:bg-brand-primary transition-colors">
                        <TrendingUp className="text-brand-primary group-hover:text-white" size={14} />
                      </div>
                      <span className="text-[10px] font-black tracking-widest uppercase text-brand-primary">{course.topic}</span>
                    </div>
                    <h3 className="font-bold text-brand-secondary text-lg mb-2 line-clamp-2 group-hover:text-brand-primary transition-colors">{course.title}</h3>
                    <p className="text-sm text-gray-500 mb-5 flex-1 line-clamp-2">{course.description}</p>
                    
                    <div className="flex items-center justify-between mt-auto">
                      <div className="flex items-center gap-1">
                        <span className="font-bold text-sm text-brand-secondary">{course.rating}</span>
                        <Star className="text-brand-yellow fill-brand-yellow" size={14} />
                        <span className="text-[11px] text-gray-400 font-medium ml-1">({course.reviewsCount})</span>
                      </div>
                      <div className="text-[10px] text-emerald-600 font-black px-3 py-1.5 bg-emerald-50 rounded-lg border border-emerald-100 uppercase tracking-wider">
                        {course.level}
                      </div>
                    </div>
                  </div>
                </div>
              ))}
            </div>
          )}
        </div>
      </div>
    </div>
  );
}
