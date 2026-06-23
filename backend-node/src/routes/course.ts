import { Router, Request, Response } from 'express';
import { prisma } from '../prisma';
import { authenticateJWT, authorizeRoles } from '../middleware/auth';
import { AuthenticatedRequest } from '../middleware/auth';

const router = Router();

// Create Course (Admin/Faculty)
router.post('/', authenticateJWT, authorizeRoles('SUPERADMIN', 'ADMIN', 'FACULTY'), async (req: AuthenticatedRequest, res: Response) => {
  try {
    const { title, description } = req.body;
    const course = await prisma.course.create({
      data: { title, description }
    });
    res.json(course);
  } catch (error) {
    res.status(500).json({ error: 'Failed to create course' });
  }
});

// Get Timeline-Grouped Videos for a Course (For Mobile App)
router.get('/:id/timeline', authenticateJWT, async (req: AuthenticatedRequest, res: Response): Promise<void> => {
  try {
    const courseId = req.params.id;
    
    // If the flutter app sends the dummy 'some-course-id', just fetch the first available course
    const course = courseId === 'some-course-id' 
      ? await prisma.course.findFirst({
          where: { modules: { some: { videos: { some: {} } } } },
          include: {
            modules: {
              include: {
                videos: {
                  orderBy: { scheduledDate: 'asc' }
                }
              }
            }
          }
        })
      : await prisma.course.findUnique({
          where: { id: courseId },
          include: {
            modules: {
              include: {
                videos: {
                  orderBy: { scheduledDate: 'asc' }
                }
              }
            }
          }
        });

    if (!course) {
      res.status(404).json({ error: 'Course not found' });
      return;
    }

    // We will extract all videos from all modules. Fallback to createdAt if scheduledDate is null.
    const allVideos = course.modules.flatMap(m => m.videos);
    
    // Sort just in case
    allVideos.sort((a, b) => {
      const dateA = a.scheduledDate || new Date();
      const dateB = b.scheduledDate || new Date();
      return dateA.getTime() - dateB.getTime();
    });

    // Auto-Group by Month -> Week -> Day
    // Note: We use ISO week logic or simple absolute week grouping for demonstration.
    const grouped: Record<string, any> = {};

    allVideos.forEach(video => {
      const date = video.scheduledDate || new Date();
      const monthName = date.toLocaleString('default', { month: 'long', year: 'numeric' }); // e.g. "June 2026"
      
      // Calculate simple week of month (1-5)
      const firstDay = new Date(date.getFullYear(), date.getMonth(), 1).getDay();
      const weekOfMonth = Math.ceil((date.getDate() + firstDay) / 7);
      const weekName = `Week ${weekOfMonth}`;
      
      const dayName = `Day ${date.getDate()}`; // e.g., "Day 15"

      if (!grouped[monthName]) grouped[monthName] = {};
      if (!grouped[monthName][weekName]) grouped[monthName][weekName] = {};
      if (!grouped[monthName][weekName][dayName]) grouped[monthName][weekName][dayName] = [];

      grouped[monthName][weekName][dayName].push(video);
    });

    // Formatting it into an array for easy frontend consumption
    const timeline = Object.keys(grouped).map(month => ({
      month,
      weeks: Object.keys(grouped[month]).map(week => ({
        week,
        days: Object.keys(grouped[month][week]).map(day => ({
          day,
          videos: grouped[month][week][day]
        }))
      }))
    }));

    res.json({
      course: { id: course.id, title: course.title },
      timeline
    });
  } catch (error) {
    console.error('Timeline error:', error);
    res.status(500).json({ error: 'Failed to generate timeline' });
  }
});

export default router;
