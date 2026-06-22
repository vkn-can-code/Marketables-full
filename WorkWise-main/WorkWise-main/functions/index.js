// index.js
const functions = require("firebase-functions");
const admin = require("firebase-admin");

// Initialize admin SDK (when deployed in Firebase it will pick proper credentials)
admin.initializeApp();

// Firestore trigger: when a new announcement is created
exports.onAnnouncementCreate = functions
  .region("asia-south1")   // optional: change to your region (asia-south1 looks like yours)
  .firestore
  .document("announcements/{announcementId}")
  .onCreate(async (snap, context) => {
    try {
      const data = snap.data() || {};
      const announcementId = context.params.announcementId || data.announcementId || snap.id;

      // Fields from your announcement doc
      const title = (data.title && data.title.toString()) || "New Announcement";
      const body = (data.description && data.description.toString()) || data.body || "";
      const officeId = (data.officeId && data.officeId.toString()) || "all";
      const priority = (data.priority && data.priority.toString()) || "Medium";

      // Decide topic (match what client subscribes to)
      const topic = officeId && officeId !== "" ? `branch_${officeId}` : "branch_all";

      console.log(`[onAnnouncementCreate] announcementId=${announcementId}, topic=${topic}, title=${title}`);

      // Prepare payload: notification (visible) + data (for navigation)
      const message = {
        notification: {
          title: title,
          body: body.length > 200 ? body.substring(0, 197) + "..." : body
        },
        data: {
          announcementId: announcementId,
          officeId: officeId,
          priority: priority
        },
        topic: topic,
        android: {
          priority: "high",
          notification: {
            channelId: "announcements_channel",
            clickAction: "FLUTTER_NOTIFICATION_CLICK"
          }
        },
        apns: {
          headers: {
            "apns-priority": "10"
          },
          payload: {
            aps: {
              sound: "default",
              category: "ANNOUNCEMENT"
            }
          }
        }
      };

      // send message to topic
      const resp = await admin.messaging().send(message);
      console.log(`[onAnnouncementCreate] Sent message: ${resp}`);
      return null;
    } catch (err) {
      console.error("[onAnnouncementCreate] Error sending notification:", err);
      throw err;
    }
  });
