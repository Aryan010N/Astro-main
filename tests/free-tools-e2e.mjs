import http from 'http';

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

async function runPhase7Tests() {
  console.log('======================================================================');
  console.log('   PHASE 7 — FREE TOOLS (ACQUISITION FUNNEL) E2E VERIFICATION');
  console.log('======================================================================\n');

  await waitForServer();
  console.log('✔ Backend is responsive on http://127.0.0.1:3000\n');

  // TEST 1: Daily Horoscope (No Login Required + Paid Chat CTA)
  console.log('--- TEST 1: Daily Horoscope (No Auth Token) ---');
  const hRes = await makeRequest({
    hostname: '127.0.0.1',
    port: 3000,
    path: '/free-tools/horoscope/daily?sign=leo',
    method: 'GET',
  });
  if (hRes.status !== 200 || !hRes.data.prediction || !hRes.data.cta?.actionLabel) {
    throw new Error(`Horoscope failed: ${JSON.stringify(hRes)}`);
  }
  console.log(`✔ Daily Horoscope for LEO (${hRes.data.date}): "${hRes.data.prediction.slice(0, 55)}..."`);
  console.log(`✔ Paid chat CTA present: "${hRes.data.cta.actionLabel}"`);

  // Invalid sign rejected
  const badSignRes = await makeRequest({
    hostname: '127.0.0.1',
    port: 3000,
    path: '/free-tools/horoscope/daily?sign=ophiuchus',
    method: 'GET',
  });
  if (badSignRes.status !== 400) {
    throw new Error(`Expected 400 for invalid zodiac sign, got ${badSignRes.status}`);
  }
  console.log('✔ Invalid zodiac sign cleanly rejected with HTTP 400');

  // TEST 2: Free Kundli Generation (No Auth Token + Paid Chat CTA)
  console.log('\n--- TEST 2: Free Kundli Generation (No Auth Token) ---');
  const kRes = await makeRequest({
    hostname: '127.0.0.1',
    port: 3000,
    path: '/free-tools/kundli',
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
  }, {
    name: 'Aarav Sharma',
    dateOfBirth: '1996-08-15',
    timeOfBirth: '14:30',
    placeOfBirth: 'New Delhi, India',
  });
  if (kRes.status !== 201 && kRes.status !== 200) {
    throw new Error(`Kundli failed: ${JSON.stringify(kRes)}`);
  }
  if (!kRes.data.rashi || !kRes.data.nakshatra || !Array.isArray(kRes.data.planetaryPositions) || !kRes.data.cta?.actionLabel) {
    throw new Error(`Incomplete Kundli payload: ${JSON.stringify(kRes.data)}`);
  }
  console.log(`✔ Kundli generated for ${kRes.data.name}: Rashi=${kRes.data.rashi}, Nakshatra=${kRes.data.nakshatra}, Lagna=${kRes.data.lagna}`);
  console.log(`✔ Planetary placements count: ${kRes.data.planetaryPositions.length}, CTA: "${kRes.data.cta.actionLabel}"`);

  // TEST 3: Compatibility / Guna Milan Calculator (No Auth Token + Paid Chat CTA)
  console.log('\n--- TEST 3: Compatibility Calculator (No Auth Token) ---');
  const cRes = await makeRequest({
    hostname: '127.0.0.1',
    port: 3000,
    path: '/free-tools/compatibility',
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
  }, {
    person1: { name: 'Aarav', dateOfBirth: '1996-08-15' },
    person2: { name: 'Ananya', dateOfBirth: '1997-04-20' },
  });
  if (cRes.status !== 201 && cRes.status !== 200) {
    throw new Error(`Compatibility failed: ${JSON.stringify(cRes)}`);
  }
  if (typeof cRes.data.totalScore !== 'number' || cRes.data.maxScore !== 36 || !Array.isArray(cRes.data.kootas) || cRes.data.kootas.length !== 8 || !cRes.data.cta?.actionLabel) {
    throw new Error(`Incomplete Compatibility payload: ${JSON.stringify(cRes.data)}`);
  }
  console.log(`✔ Compatibility calculated (${cRes.data.person1} & ${cRes.data.person2}): ${cRes.data.totalScore}/${cRes.data.maxScore} (${cRes.data.verdict})`);
  console.log(`✔ 8 Ashtakoot Kootas returned, CTA: "${cRes.data.cta.actionLabel}"`);

  console.log('\n======================================================================');
  console.log('   ALL PHASE 7 FREE TOOLS E2E TESTS PASSED CLEANLY!                   ');
  console.log('======================================================================\n');
}

runPhase7Tests().catch((err) => {
  console.error('\n❌ PHASE 7 E2E TEST FAILED:', err);
  process.exit(1);
});
