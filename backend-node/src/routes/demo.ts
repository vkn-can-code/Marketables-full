import { Router, Request, Response } from 'express';
import { prisma } from '../prisma';

const router = Router();

// GET /api/demo/checkout/:programId
// Serves a mock checkout page
router.get('/checkout/:programId', async (req: Request, res: Response): Promise<void> => {
  const { programId } = req.params;
  const token = req.query.token as string;
  
  if (!token) {
    res.status(400).send('<h1>Missing Authentication Token</h1>');
    return;
  }

  // A simple, styled HTML page mimicking a checkout
  const html = `
    <!DOCTYPE html>
    <html lang="en">
    <head>
      <meta charset="UTF-8">
      <meta name="viewport" content="width=device-width, initial-scale=1.0">
      <title>Marketable - Demo Checkout</title>
      <style>
        body { font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif; background-color: #f4f7fa; display: flex; justify-content: center; align-items: center; height: 100vh; margin: 0; }
        .card { background: white; padding: 40px; border-radius: 16px; box-shadow: 0 10px 30px rgba(0,0,0,0.1); text-align: center; max-width: 400px; width: 90%; }
        h1 { color: #0A1C40; font-size: 24px; margin-bottom: 8px; }
        p { color: #666; margin-bottom: 32px; font-size: 14px; line-height: 1.5; }
        .btn { background: #0A1C40; color: white; border: none; padding: 16px 32px; font-size: 16px; font-weight: bold; border-radius: 8px; cursor: pointer; width: 100%; transition: background 0.3s; }
        .btn:hover { background: #163264; }
        .price { font-size: 36px; font-weight: 900; color: #10B981; margin: 24px 0; }
      </style>
    </head>
    <body>
      <div class="card">
        <h1>Premium Access</h1>
        <p>Unlock all masterclasses, daily analysis, and premium educational content.</p>
        <div class="price">$0.00 <span style="font-size: 16px; color: #999;">/ demo</span></div>
        <form action="/api/demo/purchase" method="POST">
          <input type="hidden" name="token" value="${token}" />
          <input type="hidden" name="programId" value="${programId}" />
          <button type="submit" class="btn">Simulate Payment Success</button>
        </form>
      </div>
    </body>
    </html>
  `;
  
  res.send(html);
});

// POST /api/demo/purchase
// Upgrades user and redirects back to app
router.post('/purchase', async (req: Request, res: Response): Promise<void> => {
  const { token, programId } = req.body;
  
  if (!token) {
    res.status(400).send('Missing token');
    return;
  }
  
  try {
    // We need to decode the token to get the userId
    // However, since we don't have the auth middleware on this POST (it's from a form submit),
    // we can either verify the JWT manually or just fetch the user if we passed userId.
    // Let's verify the JWT manually.
    const jwt = require('jsonwebtoken');
    const decoded = jwt.verify(token, process.env.JWT_SECRET || 'fallback_secret') as { id: string };
    const userId = decoded.id;
    
    // Upgrade the user to premium
    await prisma.user.update({
      where: { id: userId },
      data: { isPremium: true }
    });
    
    // Redirect to app deep link
    res.redirect('marketables://payment/success');
  } catch (error) {
    console.error('Demo purchase error:', error);
    res.status(500).send('<h1>Payment failed or invalid token</h1>');
  }
});

export default router;
