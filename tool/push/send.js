// এডমিন প্যানেল থেকে "পুশ" টিক দেওয়া নোটিশগুলো সবার ফোনে নোটিফিকেশন হিসেবে পাঠায়।
// GitHub Actions (push-notices.yml) প্রতি কয়েক মিনিটে এটি চালায়; Cloud Function/Blaze প্ল্যান লাগে না।
const admin = require('firebase-admin');

const raw = process.env.FIREBASE_SERVICE_ACCOUNT;
if (!raw) {
  console.log('FIREBASE_SERVICE_ACCOUNT সিক্রেট নেই — কিছু পাঠানো হলো না।');
  process.exit(0);
}
admin.initializeApp({ credential: admin.credential.cert(JSON.parse(raw)) });
const db = admin.firestore();

(async () => {
  const snap = await db.collection('notices').where('push', '==', true).get();
  const now = Date.now();
  let sent = 0;
  for (const d of snap.docs) {
    const x = d.data();
    if (x.pushedAt || x.pushSkipped) continue;
    const created = x.createdAt && x.createdAt.toMillis ? x.createdAt.toMillis() : now;
    // পুরোনো (৩ দিনের বেশি) নোটিশ হঠাৎ পাঠিয়ে বিরক্ত না করতে বাদ দেওয়া হয়
    if (now - created > 3 * 24 * 3600 * 1000) {
      await d.ref.update({ pushSkipped: true });
      console.log('পুরোনো, বাদ:', d.id);
      continue;
    }
    await admin.messaging().send({
      topic: 'all',
      notification: { title: String(x.title || 'নোটিশ'), body: String(x.body || '') },
      android: { priority: 'high', notification: { channelId: 'notices' } },
    });
    await d.ref.update({ pushedAt: admin.firestore.FieldValue.serverTimestamp() });
    sent++;
    console.log('পাঠানো হয়েছে:', d.id, x.title);
  }
  console.log(`শেষ — ${sent}টি নোটিফিকেশন পাঠানো হলো।`);
})().catch((e) => {
  console.error(e);
  process.exit(1);
});
