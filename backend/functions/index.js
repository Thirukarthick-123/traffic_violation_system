const functions = require('firebase-functions');
const admin = require('firebase-admin');
admin.initializeApp();

exports.onViolationCreated = functions.firestore
  .document('violations/{violationId}')
  .onCreate(async (snap, context) => {
    const data = snap.data();
    console.log(`New Violation Detected: ${data.type} at ${data.timestamp}`);

    // Example feature: Send notification to Admin if confidence is high
    if (data.type === 'NO_HELMET') {
        const payload = {
            notification: {
                title: 'No Helmet Detected!',
                body: `Violation recorded at ${data.timestamp}`,
            }
        };
        // await admin.messaging().sendToTopic('admins', payload);
    }
  });
