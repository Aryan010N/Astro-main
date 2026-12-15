import http from 'http';
import crypto from 'crypto';
import { io } from 'socket.io-client';

function makeRequest(options, postData) {
  return new Promise((resolve, reject) => {
    const req = http.request(options, (res) => {
      let data = '';
      res.on('data', (chunk) => (data += chunk));
      res.on('end', () => {
        try {
          const parsed = JSON.parse(data);
          resolve({ status: res.statusCode, data: parsed, headers: res.headers });
        } catch {
          resolve({ status: res.statusCode, raw: data, headers: res.headers });
        }
      });
    });
    req.on('error', (err) => reject(err));
    if (postData) {
      req.write(typeof postData === 'string' ? postData : JSON.stringify(postData));
    }
    req.end();
  });
}

function sleep(ms) {
  return new Promise((r) => setTimeout(r, ms));
}

function computeHmacSignature(body, secret) {
  return crypto.createHmac('sha256', secret).update(body).digest('hex');
}

async function waitForServer() {
  for (let i = 0; i < 30; i++) {
    try {
      const res = await makeRequest({
        hostname: '127.0.0.1',
        port: 3000,
        path: '/auth/otp/request',
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
      }, { phoneNumber: '+919999999999' });
      if (res.status === 200 || res.status === 400 || res.status === 429) return;
    } catch (_) {}
    await sleep(1000);
  }
  throw new Error('Backend failed to respond on port 3000 within 30s');
}

async function loginUser(phoneNumber) {
  const reqOtp = await makeRequest({
    hostname: '127.0.0.1',
    port: 3000,
    path: '/auth/otp/request',
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
  }, { phoneNumber });

  const verifyRes = await makeRequest({
    hostname: '127.0.0.1',
    port: 3000,
    path: '/auth/otp/verify',
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
  }, { phoneNumber, requestId: reqOtp.data.requestId, otp: '123456' });

  return { token: verifyRes.data.accessToken, user: verifyRes.data.user };
}

async function creditWallet(token, userId, amountInPaise) {
  const orderRes = await makeRequest({
    hostname: '127.0.0.1',
    port: 3000,
    path: '/wallet/recharge/create-order',
    method: 'POST',
    headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${token}` },
  }, { amountInPaise });

  const orderId = orderRes.data.orderId;
  const paymentId = `pay_${Date.now()}_${Math.random().toString(36).substring(7)}`;
  const eventId = `evt_${Date.now()}_${Math.random().toString(36).substring(7)}`;
  const rawBody = JSON.stringify({
    entity: 'event',
    event: 'payment.captured',
    payload: {
      payment: { entity: { id: paymentId, amount: amountInPaise, order_id: orderId, notes: { userId } } },
      order: { entity: { id: orderId, amount: amountInPaise, status: 'paid' } },
    },
  });
  const signature = computeHmacSignature(rawBody, 'placeholder_webhook_secret');
  await makeRequest({
    hostname: '127.0.0.1',
    port: 3000,
    path: '/webhooks/payment',
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      'x-razorpay-signature': signature,
      'x-razorpay-event-id': eventId,
    },
  }, rawBody);
}

function createSocket(token) {
  return io('http://127.0.0.1:3000', {
    transports: ['websocket'],
    auth: { token },
    reconnection: false,
  });
}

async function runCompletedSession(seekerToken, expertProfileId, expertSocket, seekerSocket) {
  const reqRes = await makeRequest({
    hostname: '127.0.0.1',
    port: 3000,
    path: '/sessions/request',
    method: 'POST',
    headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${seekerToken}` },
  }, { expertId: expertProfileId, sessionType: 'CHAT' });

  const sessionId = reqRes.data.id;
  const acceptedPromise = new Promise((r) => seekerSocket.once('session:accepted', r));
  expertSocket.emit('session:accept', { sessionId });
  await acceptedPromise;

  const startedPromise = new Promise((r) => seekerSocket.once('session:started', r));
  seekerSocket.emit('session:join', { sessionId });
  expertSocket.emit('session:join', { sessionId });
  await startedPromise;

  await sleep(1200);
  await makeRequest({
    hostname: '127.0.0.1',
    port: 3000,
    path: `/sessions/${sessionId}/end`,
    method: 'POST',
    headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${seekerToken}` },
  }, { reason: 'USER_ENDED' });

  return sessionId;
}

async function runPhase6Tests() {
  console.log('======================================================================');
  console.log('   PHASE 6 — REVIEWS, MODERATION & DISCOVERY E2E VERIFICATION');
  console.log('======================================================================\n');

  await waitForServer();
  console.log('✔ Backend is responsive on http://127.0.0.1:3000\n');

  const runId = Math.floor(100000 + Math.random() * 900000);
  const expertAuth = await loginUser(`+9197${runId}01`);
  const seeker1Auth = await loginUser(`+9197${runId}02`);
  const seeker2Auth = await loginUser(`+9197${runId}03`);

  const adminRes = await makeRequest({
    hostname: '127.0.0.1',
    port: 3000,
    path: '/auth/admin/login',
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
  }, { email: 'admin@astro.com', password: 'admin123' });
  const adminToken = adminRes.data.accessToken;

  // Register and approve expert
  const kycRes = await makeRequest({
    hostname: '127.0.0.1',
    port: 3000,
    path: '/experts/kyc',
    method: 'POST',
    headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${expertAuth.token}` },
  }, {
    name: `Acharya ReviewTest ${runId}`,
    bio: 'Specialist in Vedic Kundali and Numerology.',
    experienceYears: 10,
    languages: ['Hindi', 'English'],
    expertise: ['Vedic', 'Numerology'],
    idProofType: 'Aadhaar',
    idProofNumber: '1234-5678-9012',
    payoutUpiId: 'acharya@upi',
    chatRateInPaise: 1500,
    callRateInPaise: 2500,
    videoRateInPaise: 4000,
  });
  const expertId = kycRes.data.id;

  await makeRequest({
    hostname: '127.0.0.1',
    port: 3000,
    path: `/admin/experts/${expertId}/approve`,
    method: 'POST',
    headers: { Authorization: `Bearer ${adminToken}` },
  });

  await creditWallet(seeker1Auth.token, seeker1Auth.user.id, 30000);
  await creditWallet(seeker2Auth.token, seeker2Auth.user.id, 30000);

  const expertSocket = createSocket(expertAuth.token);
  await new Promise((r) => expertSocket.on('connect', r));
  expertSocket.emit('presence:set', { status: 'ONLINE' });

  const seeker1Socket = createSocket(seeker1Auth.token);
  await new Promise((r) => seeker1Socket.on('connect', r));
  const seeker2Socket = createSocket(seeker2Auth.token);
  await new Promise((r) => seeker2Socket.on('connect', r));

  // TEST 1: Review rejected if session is NOT completed (still REQUESTED)
  console.log('--- TEST 1: Reject Review on Incomplete Session ---');
  const reqIncomplete = await makeRequest({
    hostname: '127.0.0.1',
    port: 3000,
    path: '/sessions/request',
    method: 'POST',
    headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${seeker1Auth.token}` },
  }, { expertId, sessionType: 'CHAT' });
  const incompleteSessionId = reqIncomplete.data.id;

  const badReviewRes = await makeRequest({
    hostname: '127.0.0.1',
    port: 3000,
    path: '/reviews',
    method: 'POST',
    headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${seeker1Auth.token}` },
  }, { sessionId: incompleteSessionId, rating: 5, comment: 'Too early!' });

  if (badReviewRes.status !== 400) {
    throw new Error(`Expected 400 for incomplete session review, got ${badReviewRes.status}`);
  }
  console.log(`✔ Rejected review on REQUESTED session (HTTP 400): ${badReviewRes.data.message}`);

  // Security IDOR check: seeker2 cannot read seeker1's session
  const idorCheck = await makeRequest({
    hostname: '127.0.0.1',
    port: 3000,
    path: `/sessions/${incompleteSessionId}`,
    method: 'GET',
    headers: { Authorization: `Bearer ${seeker2Auth.token}` },
  });
  if (idorCheck.status !== 401) {
    throw new Error(`Security IDOR check failed: expected 401, got ${idorCheck.status}`);
  }
  console.log('✔ Security IDOR check passed: non-participant blocked from reading session (HTTP 401)');

  await makeRequest({
    hostname: '127.0.0.1',
    port: 3000,
    path: `/sessions/${incompleteSessionId}/end`,
    method: 'POST',
    headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${seeker1Auth.token}` },
  }, { reason: 'USER_ENDED' });

  // TEST 2: Submit review on completed session & prevent duplicate review
  console.log('\n--- TEST 2: Completed Session Review & Duplicate Prevention ---');
  const sessionId1 = await runCompletedSession(seeker1Auth.token, expertId, expertSocket, seeker1Socket);

  const review1Res = await makeRequest({
    hostname: '127.0.0.1',
    port: 3000,
    path: '/reviews',
    method: 'POST',
    headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${seeker1Auth.token}` },
  }, { sessionId: sessionId1, rating: 5, comment: 'Very insightful reading!' });

  if (review1Res.status !== 201) {
    throw new Error(`Expected 201 creating review 1, got ${review1Res.status}: ${JSON.stringify(review1Res.data)}`);
  }
  console.log(`✔ Review 1 created (5★). Expert rating: ${review1Res.data.expertRating}, totalReviews: ${review1Res.data.expertTotalReviews}`);

  const dupRes = await makeRequest({
    hostname: '127.0.0.1',
    port: 3000,
    path: '/reviews',
    method: 'POST',
    headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${seeker1Auth.token}` },
  }, { sessionId: sessionId1, rating: 1, comment: 'Duplicate attempt' });

  if (dupRes.status !== 409) {
    throw new Error(`Expected 409 for duplicate session review, got ${dupRes.status}`);
  }
  console.log(`✔ Duplicate review on same session blocked (HTTP 409): ${dupRes.data.message}`);

  // TEST 3: Second completed session updates expert average rating accurately
  console.log('\n--- TEST 3: Average Rating Recalculation & Discovery Filtering ---');
  const sessionId2 = await runCompletedSession(seeker2Auth.token, expertId, expertSocket, seeker2Socket);

  const review2Res = await makeRequest({
    hostname: '127.0.0.1',
    port: 3000,
    path: '/reviews',
    method: 'POST',
    headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${seeker2Auth.token}` },
  }, { sessionId: sessionId2, rating: 3, comment: 'Abusive spam test review' });

  if (review2Res.data.expertRating !== 4 || review2Res.data.expertTotalReviews !== 2) {
    throw new Error(`Expected average rating 4.0 (2 reviews), got ${review2Res.data.expertRating} (${review2Res.data.expertTotalReviews})`);
  }
  console.log(`✔ Average rating updated accurately: (5 + 3) / 2 = ${review2Res.data.expertRating}★ (2 reviews)`);

  // Discovery search/filter test
  const searchRes = await makeRequest({
    hostname: '127.0.0.1',
    port: 3000,
    path: `/sessions/experts?search=ReviewTest%20${runId}&expertise=Vedic&language=Hindi&minRating=3.5&sortBy=rating`,
    method: 'GET',
    headers: { Authorization: `Bearer ${seeker1Auth.token}` },
  });
  if (searchRes.status !== 200 || !Array.isArray(searchRes.data) || searchRes.data.length !== 1) {
    throw new Error(`Discovery filter failed: ${JSON.stringify(searchRes.data)}`);
  }
  console.log(`✔ Discovery search/filter returned matching expert with rating ${searchRes.data[0].rating}★`);

  // Expert dashboard reviews check
  const myReviewsRes = await makeRequest({
    hostname: '127.0.0.1',
    port: 3000,
    path: '/reviews/me',
    method: 'GET',
    headers: { Authorization: `Bearer ${expertAuth.token}` },
  });
  if (myReviewsRes.status !== 200 || myReviewsRes.data.totalReviews !== 2) {
    throw new Error(`Expert /reviews/me check failed: ${JSON.stringify(myReviewsRes.data)}`);
  }
  console.log(`✔ Expert dashboard /reviews/me shows ${myReviewsRes.data.totalReviews} reviews (${myReviewsRes.data.averageRating}★)`);

  // TEST 4: Admin flags & removes abusive review -> rating recalculates
  console.log('\n--- TEST 4: Admin Review Moderation (Flag & Remove) ---');
  const adminList = await makeRequest({
    hostname: '127.0.0.1',
    port: 3000,
    path: '/admin/reviews',
    method: 'GET',
    headers: { Authorization: `Bearer ${adminToken}` },
  });
  const targetReview = adminList.data.find((r) => r.id === review2Res.data.id);
  if (!targetReview) {
    throw new Error('Admin could not view submitted review in /admin/reviews');
  }
  console.log('✔ Admin viewed review in moderation queue');

  await makeRequest({
    hostname: '127.0.0.1',
    port: 3000,
    path: `/admin/reviews/${targetReview.id}/flag`,
    method: 'POST',
    headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${adminToken}` },
  }, { reason: 'Flagged for abusive language' });
  console.log('✔ Admin flagged abusive review');

  const removeRes = await makeRequest({
    hostname: '127.0.0.1',
    port: 3000,
    path: `/admin/reviews/${targetReview.id}?reason=Removed%20abusive%20review`,
    method: 'DELETE',
    headers: { Authorization: `Bearer ${adminToken}` },
  });

  if (!removeRes.data || removeRes.data.expertRating !== 5 || removeRes.data.expertTotalReviews !== 1) {
    throw new Error(`Expected rating to recalculate to 5.0 (1 review), got status=${removeRes.status} data=${JSON.stringify(removeRes.data)} raw=${removeRes.raw}`);
  }
  console.log(`✔ Admin removed abusive review; expert rating recalculated to ${removeRes.data.expertRating}★ (1 review)`);

  const publicReviews = await makeRequest({
    hostname: '127.0.0.1',
    port: 3000,
    path: `/reviews/expert/${expertId}`,
    method: 'GET',
    headers: { Authorization: `Bearer ${seeker1Auth.token}` },
  });
  if (publicReviews.data.reviews.length !== 1) {
    throw new Error(`Expected 1 remaining public review, got ${publicReviews.data.reviews.length}`);
  }
  console.log('✔ Removed review is hidden from public expert profile');

  seeker1Socket.disconnect();
  seeker2Socket.disconnect();
  expertSocket.disconnect();

  console.log('\n======================================================================');
  console.log('   ALL PHASE 6 REVIEWS, MODERATION & DISCOVERY TESTS PASSED!          ');
  console.log('======================================================================\n');
}

runPhase6Tests().catch((err) => {
  console.error('\n❌ PHASE 6 E2E TEST FAILED:', err);
  process.exit(1);
});
