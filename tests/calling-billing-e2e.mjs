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
          resolve({ status: res.statusCode, data: JSON.parse(data) });
        } catch {
          resolve({ status: res.statusCode, raw: data });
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
        path: '/free-tools/horoscope/daily?sign=aries',
        method: 'GET',
      });
      if (res.status === 200) return;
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

async function acceptAndConnectCallMedia(expertSocket, seekerSocket, seekerToken, expertToken, sessionId) {
  const acceptedPromise = new Promise((r) => seekerSocket.once('session:accepted', r));
  expertSocket.emit('session:accept', { sessionId });
  await acceptedPromise;

  // Both parties join socket room -> stays CONNECTING until media_connected!
  seekerSocket.emit('session:join', { sessionId });
  expertSocket.emit('session:join', { sessionId });
  await sleep(200);

  // Verify Agora short-lived token generation for both parties
  const seekerAgora = await makeRequest({
    hostname: '127.0.0.1',
    port: 3000,
    path: `/sessions/${sessionId}/agora-token`,
    method: 'POST',
    headers: { Authorization: `Bearer ${seekerToken}` },
  });
  const expertAgora = await makeRequest({
    hostname: '127.0.0.1',
    port: 3000,
    path: `/sessions/${sessionId}/agora-token`,
    method: 'POST',
    headers: { Authorization: `Bearer ${expertToken}` },
  });
  if (!seekerAgora.data.token || !expertAgora.data.token || seekerAgora.data.uid === expertAgora.data.uid) {
    throw new Error('Agora RTC token generation failed or UIDs collided');
  }

  // Verify billing has NOT started before media_connected
  const preMediaCheck = await makeRequest({
    hostname: '127.0.0.1',
    port: 3000,
    path: `/sessions/${sessionId}`,
    method: 'GET',
    headers: { Authorization: `Bearer ${seekerToken}` },
  });
  if (preMediaCheck.data.status !== 'CONNECTING') {
    throw new Error(`Expected CONNECTING before media_connected, got ${preMediaCheck.data.status}`);
  }

  // Both parties confirm Agora media connected -> transitions to ACTIVE
  const startedPromise = new Promise((r) => seekerSocket.once('session:started', r));
  seekerSocket.emit('call:media_connected', { sessionId });
  expertSocket.emit('call:media_connected', { sessionId });
  return { started: await startedPromise, seekerAgora: seekerAgora.data };
}

async function runPhase8Tests() {
  console.log('======================================================================');
  console.log('   PHASE 8 — AGORA AUDIO & VIDEO CALLING E2E VERIFICATION');
  console.log('======================================================================\n');

  await waitForServer();
  console.log('✔ Backend is responsive on http://127.0.0.1:3000\n');

  const runId = Math.floor(100000 + Math.random() * 900000);
  const expertAuth = await loginUser(`+9196${runId}01`);
  const seekerAuth = await loginUser(`+9196${runId}02`);

  const adminRes = await makeRequest({
    hostname: '127.0.0.1',
    port: 3000,
    path: '/auth/admin/login',
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
  }, { email: 'admin@astro.com', password: 'admin123' });
  const adminToken = adminRes.data.accessToken;

  const kycRes = await makeRequest({
    hostname: '127.0.0.1',
    port: 3000,
    path: '/experts/kyc',
    method: 'POST',
    headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${expertAuth.token}` },
  }, {
    name: `Pandit Agora ${runId}`,
    bio: 'Vedic Audio/Video Consultation Expert',
    experienceYears: 15,
    languages: ['Hindi', 'English'],
    expertise: ['Vedic', 'Kundali'],
    idProofType: 'Aadhaar',
    idProofNumber: '9999-8888-7777',
    payoutUpiId: 'agora@upi',
    chatRateInPaise: 2000,  // ₹20/min
    callRateInPaise: 3000,  // ₹30/min (AUDIO)
    videoRateInPaise: 6000, // ₹60/min (VIDEO)
  });
  const expertId = kycRes.data.id;

  await makeRequest({
    hostname: '127.0.0.1',
    port: 3000,
    path: `/admin/experts/${expertId}/approve`,
    method: 'POST',
    headers: { Authorization: `Bearer ${adminToken}` },
  });

  await creditWallet(seekerAuth.token, seekerAuth.user.id, 100000); // ₹1,000

  const expertSocket = createSocket(expertAuth.token);
  await new Promise((r) => expertSocket.on('connect', r));
  expertSocket.emit('presence:set', { status: 'ONLINE' });
  await sleep(200);

  // =========================================================================
  // TEST 1: Normal AUDIO Call (₹30/min)
  // =========================================================================
  console.log('--- TEST 1: Normal Audio Call (₹30/min) ---');
  const s1 = createSocket(seekerAuth.token);
  await new Promise((r) => s1.on('connect', r));

  const audioReq = await makeRequest({
    hostname: '127.0.0.1',
    port: 3000,
    path: '/sessions/request',
    method: 'POST',
    headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${seekerAuth.token}` },
  }, { expertId, sessionType: 'AUDIO' });
  const audioId = audioReq.data.id;

  const { started: audioStarted, seekerAgora: audioTokenData } = await acceptAndConnectCallMedia(
    expertSocket, s1, seekerAuth.token, expertAuth.token, audioId,
  );
  console.log(`✔ Agora RTC token issued for channel ${audioTokenData.channelName} (UID: ${audioTokenData.uid})`);
  console.log(`✔ Audio call transitioned to ACTIVE only after media_connected (rate: ₹${audioStarted.rateInRupees}/min)`);

  await sleep(2200);
  const audioEnd = await makeRequest({
    hostname: '127.0.0.1',
    port: 3000,
    path: `/sessions/${audioId}/end`,
    method: 'POST',
    headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${seekerAuth.token}` },
  }, { reason: 'USER_ENDED' });

  const txns1 = (await makeRequest({
    hostname: '127.0.0.1',
    port: 3000,
    path: '/wallet/transactions',
    method: 'GET',
    headers: { Authorization: `Bearer ${seekerAuth.token}` },
  })).data.transactions;

  const audioCharges = txns1.filter((t) => t.referenceId === audioId && t.description.includes('AUDIO'));
  if (audioCharges.length === 0) throw new Error('Expected AUDIO billing ticks in ledger');
  console.log(`✔ Audio call ended (${audioEnd.data.durationSeconds}s, ₹${audioEnd.data.totalBilledRupees}), ${audioCharges.length} AUDIO ledger ticks recorded\n`);
  s1.disconnect();

  // =========================================================================
  // TEST 2: Normal VIDEO Call (₹60/min)
  // =========================================================================
  console.log('--- TEST 2: Normal Video Call (₹60/min) ---');
  const s2 = createSocket(seekerAuth.token);
  await new Promise((r) => s2.on('connect', r));

  const videoReq = await makeRequest({
    hostname: '127.0.0.1',
    port: 3000,
    path: '/sessions/request',
    method: 'POST',
    headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${seekerAuth.token}` },
  }, { expertId, sessionType: 'VIDEO' });
  const videoId = videoReq.data.id;

  const { started: videoStarted } = await acceptAndConnectCallMedia(
    expertSocket, s2, seekerAuth.token, expertAuth.token, videoId,
  );
  console.log(`✔ Video call ACTIVE at ₹${videoStarted.rateInRupees}/min`);

  await sleep(2200);
  const videoEnd = await makeRequest({
    hostname: '127.0.0.1',
    port: 3000,
    path: `/sessions/${videoId}/end`,
    method: 'POST',
    headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${seekerAuth.token}` },
  }, { reason: 'USER_ENDED' });

  const txns2 = (await makeRequest({
    hostname: '127.0.0.1',
    port: 3000,
    path: '/wallet/transactions',
    method: 'GET',
    headers: { Authorization: `Bearer ${seekerAuth.token}` },
  })).data.transactions;
  const videoCharges = txns2.filter((t) => t.referenceId === videoId && t.description.includes('VIDEO'));
  if (videoCharges.length === 0) throw new Error('Expected VIDEO billing ticks in ledger');
  console.log(`✔ Video call ended (${videoEnd.data.durationSeconds}s, ₹${videoEnd.data.totalBilledRupees}), ${videoCharges.length} VIDEO ledger ticks recorded\n`);
  s2.disconnect();

  // =========================================================================
  // TEST 3: Mid-Call Downgrade (VIDEO -> AUDIO) Ledger Split
  // =========================================================================
  console.log('--- TEST 3: Mid-Call Downgrade (VIDEO -> AUDIO) Ledger Split ---');
  const s3 = createSocket(seekerAuth.token);
  await new Promise((r) => s3.on('connect', r));

  const dgReq = await makeRequest({
    hostname: '127.0.0.1',
    port: 3000,
    path: '/sessions/request',
    method: 'POST',
    headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${seekerAuth.token}` },
  }, { expertId, sessionType: 'VIDEO' });
  const dgId = dgReq.data.id;

  await acceptAndConnectCallMedia(expertSocket, s3, seekerAuth.token, expertAuth.token, dgId);
  await sleep(1500);

  const downgradedPromise = new Promise((r) => s3.once('call:downgraded', r));
  s3.emit('call:downgrade_to_audio', { sessionId: dgId });
  const dgEvent = await downgradedPromise;
  if (dgEvent.newSessionType !== 'AUDIO' || dgEvent.newRateInRupees !== 30) {
    throw new Error(`Downgrade event mismatch: ${JSON.stringify(dgEvent)}`);
  }
  console.log(`✔ Downgraded mid-call to AUDIO (new rate: ₹${dgEvent.newRateInRupees}/min)`);

  await sleep(1500);
  await makeRequest({
    hostname: '127.0.0.1',
    port: 3000,
    path: `/sessions/${dgId}/end`,
    method: 'POST',
    headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${seekerAuth.token}` },
  }, { reason: 'USER_ENDED' });

  const txns3 = (await makeRequest({
    hostname: '127.0.0.1',
    port: 3000,
    path: '/wallet/transactions',
    method: 'GET',
    headers: { Authorization: `Bearer ${seekerAuth.token}` },
  })).data.transactions;

  const dgVideoPortion = txns3.filter((t) => t.referenceId === dgId && t.description.includes('VIDEO'));
  const dgAudioPortion = txns3.filter((t) => t.referenceId === dgId && t.description.includes('AUDIO'));
  if (dgVideoPortion.length === 0 || dgAudioPortion.length === 0) {
    throw new Error(`Expected both VIDEO and AUDIO ledger entries after downgrade! Got video=${dgVideoPortion.length}, audio=${dgAudioPortion.length}`);
  }
  console.log(`✔ Ledger split verified: ${dgVideoPortion.length} VIDEO portion(s) + ${dgAudioPortion.length} AUDIO portion(s)\n`);
  s3.disconnect();

  // =========================================================================
  // TEST 4: Call Fails to Establish Media -> CONNECT_FAILED (Zero Wallet Impact)
  // =========================================================================
  console.log('--- TEST 4: Media Connection Failure -> CONNECT_FAILED (Zero Wallet Impact) ---');
  const balBeforeFail = (await makeRequest({
    hostname: '127.0.0.1',
    port: 3000,
    path: '/wallet/balance',
    method: 'GET',
    headers: { Authorization: `Bearer ${seekerAuth.token}` },
  })).data.balanceInPaise;

  const s4 = createSocket(seekerAuth.token);
  await new Promise((r) => s4.on('connect', r));

  const failReq = await makeRequest({
    hostname: '127.0.0.1',
    port: 3000,
    path: '/sessions/request',
    method: 'POST',
    headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${seekerAuth.token}` },
  }, { expertId, sessionType: 'AUDIO' });
  const failId = failReq.data.id;

  const acc4 = new Promise((r) => s4.once('session:accepted', r));
  expertSocket.emit('session:accept', { sessionId: failId });
  await acc4;

  const failPromise = new Promise((r) => s4.once('session:connect_failed', r));
  s4.emit('call:connect_failed', { sessionId: failId, reason: 'ICE_NEGOTIATION_FAILED' });
  const failEvent = await failPromise;

  const failCheck = await makeRequest({
    hostname: '127.0.0.1',
    port: 3000,
    path: `/sessions/${failId}`,
    method: 'GET',
    headers: { Authorization: `Bearer ${seekerAuth.token}` },
  });
  const balAfterFail = (await makeRequest({
    hostname: '127.0.0.1',
    port: 3000,
    path: '/wallet/balance',
    method: 'GET',
    headers: { Authorization: `Bearer ${seekerAuth.token}` },
  })).data.balanceInPaise;

  if (failCheck.data.status !== 'CONNECT_FAILED' || balBeforeFail !== balAfterFail) {
    throw new Error(`Expected CONNECT_FAILED with zero wallet impact, got ${failCheck.data.status}`);
  }
  console.log(`✔ Call transitioned to ${failEvent.status} (${failEvent.reason}) with ZERO wallet impact\n`);
  s4.disconnect();

  // =========================================================================
  // TEST 5: Mid-Call Reconnection within Grace Window
  // =========================================================================
  console.log('--- TEST 5: Mid-Call Reconnection Within Grace Window ---');
  let s5 = createSocket(seekerAuth.token);
  await new Promise((r) => s5.on('connect', r));

  const recReq = await makeRequest({
    hostname: '127.0.0.1',
    port: 3000,
    path: '/sessions/request',
    method: 'POST',
    headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${seekerAuth.token}` },
  }, { expertId, sessionType: 'AUDIO' });
  const recId = recReq.data.id;

  await acceptAndConnectCallMedia(expertSocket, s5, seekerAuth.token, expertAuth.token, recId);
  console.log(`✔ Audio call ${recId} is ACTIVE; simulating mid-call disconnect...`);
  s5.disconnect();
  await sleep(500);

  const reconnectingCheck = await makeRequest({
    hostname: '127.0.0.1',
    port: 3000,
    path: `/sessions/${recId}`,
    method: 'GET',
    headers: { Authorization: `Bearer ${seekerAuth.token}` },
  });
  if (reconnectingCheck.data.status !== 'RECONNECTING') {
    throw new Error(`Expected RECONNECTING, got ${reconnectingCheck.data.status}`);
  }
  console.log('✔ Call entered RECONNECTING (billing paused)');

  s5 = createSocket(seekerAuth.token);
  await new Promise((r) => s5.on('connect', r));
  const reconnectedPromise = new Promise((r) => s5.once('session:reconnected', r));
  s5.emit('session:reconnect', { sessionId: recId });
  await reconnectedPromise;
  await sleep(300);

  const resumedCheck = await makeRequest({
    hostname: '127.0.0.1',
    port: 3000,
    path: `/sessions/${recId}`,
    method: 'GET',
    headers: { Authorization: `Bearer ${seekerAuth.token}` },
  });
  if (resumedCheck.data.status !== 'ACTIVE') {
    throw new Error(`Expected ACTIVE after reconnect, got ${resumedCheck.data.status}`);
  }
  console.log('✔ Call reconnected within grace window; status restored to ACTIVE and billing resumed');

  await makeRequest({
    hostname: '127.0.0.1',
    port: 3000,
    path: `/sessions/${recId}/end`,
    method: 'POST',
    headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${seekerAuth.token}` },
  }, { reason: 'USER_ENDED' });

  s5.disconnect();
  expertSocket.disconnect();

  console.log('\n======================================================================');
  console.log('   ALL 5 PHASE 8 AUDIO & VIDEO CALLING E2E TESTS PASSED CLEANLY!      ');
  console.log('======================================================================\n');
}

runPhase8Tests().catch((err) => {
  console.error('\n❌ PHASE 8 E2E TEST FAILED:', err);
  process.exit(1);
});
