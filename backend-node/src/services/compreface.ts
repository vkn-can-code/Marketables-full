export class CompreFaceService {
  private baseUrl: string;
  private apiKey: string;

  constructor() {
    this.baseUrl = process.env.COMPREFACE_URL || 'http://localhost:8000';
    this.apiKey = process.env.COMPREFACE_API_KEY || '00000000-0000-0000-0000-000000000002';
  }

  /**
   * Enroll a new face for a subject.
   * @param imageBuffer Buffer containing the image (JPEG/PNG)
   * @param subjectId The unique ID of the user (e.g. User.id)
   */
  async enrollFace(imageBuffer: Buffer, subjectId: string): Promise<any> {
    try {
      const formData = new FormData();
      const blob = new Blob([new Uint8Array(imageBuffer)], { type: 'image/jpeg' });
      formData.append('file', blob, 'face.jpg');

      const response = await fetch(`${this.baseUrl}/api/v1/recognition/faces?subject=${encodeURIComponent(subjectId)}&det_prob_threshold=0.80`, {
        method: 'POST',
        headers: {
          'x-api-key': this.apiKey,
        },
        body: formData,
      });

      if (!response.ok) {
        const err = await response.text();
        let message = err;
        try {
          const parsed = JSON.parse(err);
          if (parsed.message) message = parsed.message;
        } catch (_) {}
        throw new Error(`CompreFace API Error: ${message}`);
      }

      return await response.json();
    } catch (error: any) {
      console.error('enrollFace exception:', error);
      throw error;
    }
  }

  /**
   * Verify that a face matches a specific subject (used after OTP identifies the user).
   * Scans all subjects in the recognize result to find the target user's ID.
   * @param imageBuffer Buffer containing the image (JPEG/PNG)
   * @param subjectId The user ID to verify against
   */
  async verifyFace(imageBuffer: Buffer, subjectId: string): Promise<{ match: boolean; similarity: number }> {
    const formData = new FormData();
    const blob = new Blob([new Uint8Array(imageBuffer)], { type: 'image/jpeg' });
    formData.append('file', blob, 'face.jpg');

    const response = await fetch(`${this.baseUrl}/api/v1/recognition/recognize?det_prob_threshold=0.70&limit=10`, {
      method: 'POST',
      headers: { 'x-api-key': this.apiKey },
      body: formData,
    });

    if (!response.ok) {
      const err = await response.text();
      let message = err;
      try {
        const parsed = JSON.parse(err);
        if (parsed.message) message = parsed.message;
      } catch (_) {}
      throw new Error(`CompreFace Verify Error: ${message}`);
    }

    const data = await response.json();
    if (!data.result || data.result.length === 0) {
      console.log(`[CompreFace] No face detected in frame (det_prob < 0.70)`);
      return { match: false, similarity: 0 };
    }

    // Search ALL subjects across ALL detected faces for this specific user
    for (const faceResult of data.result) {
      const subjects: Array<{ subject: string; similarity: number }> = faceResult.subjects || [];
      const userSubject = subjects.find(s => s.subject === subjectId);
      if (userSubject) {
        // 0.80 is standard threshold for CompreFace verification
        const match = userSubject.similarity >= 0.80;
        console.log(`[CompreFace] User ${subjectId} matched with similarity: ${userSubject.similarity} (match=${match})`);
        return { match, similarity: userSubject.similarity };
      }
    }

    console.log(`[CompreFace] Subject ${subjectId} not found in subjects:`, data.result.map((r: any) => r.subjects));
    // User's subject not found in any result
    return { match: false, similarity: 0 };
  }



  async deleteSubject(subjectId: string): Promise<any> {
    try {
      const response = await fetch(`${this.baseUrl}/api/v1/recognition/faces?subject=${encodeURIComponent(subjectId)}`, {
        method: 'DELETE',
        headers: {
          'x-api-key': this.apiKey,
        }
      });
      if (!response.ok && response.status !== 404) {
        const err = await response.text();
        throw new Error(`CompreFace API Error on Delete: ${err}`);
      }
      if (response.status !== 404) {
        return await response.json();
      }
      return { deleted: true };
    } catch (error: any) {
      console.error('deleteSubject exception:', error);
      throw error;
    }
  }
}
