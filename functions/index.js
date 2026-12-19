// ঐচ্ছিক: এডমিন প্যানেলে "পুশ নোটিফিকেশন পাঠান" টিক দিলে সবার ফোনে নোটিফিকেশন যাবে।
// এর জন্য Firebase Blaze (pay-as-you-go) প্ল্যান লাগে — ছোট অ্যাপে সাধারণত বিল শূন্য।
const { onDocumentCreated } = require('firebase-functions/v2/firestore');
const admin = require('firebase-admin');
admin.initializeApp();

exports.pushNotice = onDocumentCreated('notices/{id}', async (event) => {
  const d = event.data && event.data.data();
  if (!d || !d.push) return;
  await admin.messaging().send({
    topic: 'all',
    notification: { title: d.title || '', body: d.body || '' },
    android: { priority: 'high' },
  });
  await event.data.ref.update({ pushedAt: admin.firestore.FieldValue.serverTimestamp() });
});
