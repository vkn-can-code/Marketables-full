import { Router, Request, Response } from 'express';
import { prisma } from '../prisma';
import { authenticateJWT, authorizeRoles } from '../middleware/auth';
import { AuthenticatedRequest } from '../middleware/auth';

const router = Router();

// Create a Quiz (Faculty/Admin)
router.post('/', authenticateJWT, authorizeRoles('SUPERADMIN', 'ADMIN', 'FACULTY'), async (req: AuthenticatedRequest, res: Response) => {
  try {
    const { videoId, title, questions } = req.body;
    
    // Simple creation block
    const quiz = await prisma.quiz.create({
      data: {
        title,
        videoId,
        questions: {
          create: questions.map((q: any) => ({
            text: q.text,
            options: {
              create: q.options.map((opt: any) => ({
                text: opt.text,
                isCorrect: opt.isCorrect
              }))
            }
          }))
        }
      }
    });
    res.json(quiz);
  } catch (error) {
    res.status(500).json({ error: 'Failed to create quiz' });
  }
});

// Submit a Quiz Attempt (Student)
// Fulfills requirement: "attending the quiz only matter theres no pass mark"
router.post('/:quizId/attempt', authenticateJWT, async (req: AuthenticatedRequest, res: Response): Promise<void> => {
  try {
    const userId = req.user!.id;
    const { quizId } = req.params;
    
    // We log the attempt, which is enough to satisfy the "completed" requirement
    const attempt = await prisma.quizAttempt.create({
      data: {
        userId,
        quizId,
        score: req.body.score || 0 // They can optionally send the score, but we don't block them based on it
      }
    });

    res.json({
      message: 'Quiz attempt recorded successfully. You may proceed to the next video.',
      attempt
    });
  } catch (error) {
    console.error('Quiz attempt error:', error);
    res.status(500).json({ error: 'Failed to record quiz attempt' });
  }
});

// Get Quiz for a Video (Student)
router.get('/video/:videoId', authenticateJWT, async (req: AuthenticatedRequest, res: Response): Promise<void> => {
  try {
    const { videoId } = req.params;
    const quiz = await prisma.quiz.findUnique({
      where: { videoId },
      include: {
        questions: {
          include: {
            options: true
          }
        }
      }
    });
    
    if (!quiz) {
      res.status(404).json({ error: 'No quiz found for this video' });
      return;
    }
    
    res.json(quiz);
  } catch (error) {
    res.status(500).json({ error: 'Failed to fetch quiz' });
  }
});

export default router;
