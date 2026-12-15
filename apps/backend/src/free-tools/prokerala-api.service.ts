import { Injectable, Logger } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import axios from 'axios';
import { createHash } from 'crypto';
import { RedisService } from '../redis/redis.service.js';
import { CheckCompatibilityDto, GenerateKundliDto } from './dto/free-tools.dto.js';

@Injectable()
export class ProkeralaApiService {
  private readonly logger = new Logger(ProkeralaApiService.name);
  private readonly clientId: string;
  private readonly clientSecret: string;
  private readonly isMockMode: boolean;

  constructor(
    private readonly config: ConfigService,
    private readonly redis: RedisService,
  ) {
    this.clientId = this.config.get<string>('PROKERALA_CLIENT_ID') || 'prokerala_placeholder_client_id';
    this.clientSecret = this.config.get<string>('PROKERALA_CLIENT_SECRET') || 'prokerala_placeholder_secret';
    this.isMockMode =
      !this.clientId ||
      this.clientId.includes('placeholder') ||
      !this.clientSecret ||
      this.clientSecret.includes('placeholder');

    if (this.isMockMode) {
      this.logger.log('ProkeralaApiService running in MOCK_SANDBOX mode. Add PROKERALA_CLIENT_ID/SECRET to enable live API.');
    } else {
      this.logger.log('ProkeralaApiService initialized in LIVE mode.');
    }
  }

  private async getAccessToken(): Promise<string> {
    const cacheKey = 'prokerala:oauth:token';
    const cached = await this.redis.get(cacheKey);
    if (cached) return cached;

    const params = new URLSearchParams({
      grant_type: 'client_credentials',
      client_id: this.clientId,
      client_secret: this.clientSecret,
    });

    const res = await axios.post('https://api.prokerala.com/token', params.toString(), {
      headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
      timeout: 10000,
    });

    const token = res.data.access_token as string;
    const ttl = Math.max(60, Number(res.data.expires_in || 3600) - 60);
    await this.redis.set(cacheKey, token, ttl);
    return token;
  }

  async fetchDailyHoroscope(sign: string, dateStr: string) {
    if (!this.isMockMode) {
      try {
        const token = await this.getAccessToken();
        const res = await axios.get('https://api.prokerala.com/v2/horoscope/daily', {
          params: { sign: sign.toLowerCase(), datetime: `${dateStr}T00:00:00+05:30` },
          headers: { Authorization: `Bearer ${token}` },
          timeout: 10000,
        });
        return {
          provider: 'prokerala_live',
          sign: sign.toLowerCase(),
          date: dateStr,
          prediction: res.data?.data?.daily_prediction?.prediction || 'Favorable planetary alignment today.',
          luckyNumber: '7',
          luckyColor: 'Saffron Gold',
          mood: 'Balanced',
        };
      } catch (err: any) {
        this.logger.warn(`Prokerala live horoscope fallback: ${err.message}`);
      }
    }

    const signData: Record<string, { prediction: string; color: string; number: string; mood: string }> = {
      aries: {
        prediction: 'Mars energizes your career house today. Take decisive steps on pending proposals, but avoid impulsive financial commitments.',
        color: 'Crimson Gold',
        number: '9',
        mood: 'Driven',
      },
      taurus: {
        prediction: 'Venus brings harmony to close relationships and creative clarity. A steady, patient approach yields lasting gains.',
        color: 'Emerald Green',
        number: '6',
        mood: 'Grounded',
      },
      gemini: {
        prediction: 'Mercury sharpens your communication skills. Important conversations with mentors or partners flow smoothly today.',
        color: 'Saffron Yellow',
        number: '5',
        mood: 'Curious',
      },
      cancer: {
        prediction: 'The Moon heightens intuition and emotional insight. Prioritize home peace and trust your instincts on personal matters.',
        color: 'Pearl White',
        number: '2',
        mood: 'Reflective',
      },
      leo: {
        prediction: 'Solar vitality puts you in the spotlight. Recognition from seniors is likely—lead with generosity and clarity.',
        color: 'Royal Gold',
        number: '1',
        mood: 'Confident',
      },
      virgo: {
        prediction: 'Detail-oriented focus helps you resolve a lingering bottleneck. A disciplined routine boosts both health and productivity.',
        color: 'Olive',
        number: '5',
        mood: 'Analytical',
      },
      libra: {
        prediction: 'Balance returns to partnerships and collaborative ventures. Diplomatic choices open a promising new avenue.',
        color: 'Rose Quartz',
        number: '6',
        mood: 'Harmonious',
      },
      scorpio: {
        prediction: 'Deep transformation favors research, strategy, and financial planning. Keep confidential plans close until finalized.',
        color: 'Deep Maroon',
        number: '8',
        mood: 'Focused',
      },
      sagittarius: {
        prediction: 'Jupiter inspires learning, travel planning, and big-picture optimism. A mentor figure offers timely guidance.',
        color: 'Amber',
        number: '3',
        mood: 'Optimistic',
      },
      capricorn: {
        prediction: 'Saturn rewards steady effort and long-term structure. Tangible progress in professional responsibilities is highlighted.',
        color: 'Midnight Blue',
        number: '8',
        mood: 'Determined',
      },
      aquarius: {
        prediction: 'Innovative ideas attract supportive collaborators. Network openly and stay receptive to unconventional solutions.',
        color: 'Electric Indigo',
        number: '4',
        mood: 'Visionary',
      },
      pisces: {
        prediction: 'Spiritual and creative energies peak today. Meditation or artistic work brings clarity to an upcoming decision.',
        color: 'Seafoam',
        number: '7',
        mood: 'Serene',
      },
    };

    const entry = signData[sign.toLowerCase()] || signData.aries;
    return {
      provider: 'prokerala_sandbox',
      sign: sign.toLowerCase(),
      date: dateStr,
      prediction: entry.prediction,
      luckyNumber: entry.number,
      luckyColor: entry.color,
      mood: entry.mood,
    };
  }

  async generateKundli(dto: GenerateKundliDto) {
    const lat = dto.latitude ?? 28.6139;
    const lon = dto.longitude ?? 77.209;

    if (!this.isMockMode) {
      try {
        const token = await this.getAccessToken();
        const res = await axios.get('https://api.prokerala.com/v2/astrology/kundli', {
          params: {
            ayanamsa: 1,
            coordinates: `${lat},${lon}`,
            datetime: `${dto.dateOfBirth}T${dto.timeOfBirth}:00+05:30`,
          },
          headers: { Authorization: `Bearer ${token}` },
          timeout: 10000,
        });
        const data = res.data?.data;
        return {
          provider: 'prokerala_live',
          name: dto.name,
          birthDetails: { ...dto, latitude: lat, longitude: lon },
          nakshatra: data?.nakshatra_details?.nakshatra?.name || 'Rohini',
          rashi: data?.nakshatra_details?.chandra_rasi?.name || 'Vrishabha',
          sunSign: data?.nakshatra_details?.soorya_rasi?.name || 'Simha',
          lagna: data?.nakshatra_details?.zodiac?.name || 'Mesha',
          manglikStatus: data?.mangal_dosha?.has_dosha ? 'Manglik Present' : 'Non-Manglik',
          planetaryPositions: data?.planet_position || [],
        };
      } catch (err: any) {
        this.logger.warn(`Prokerala live kundli fallback: ${err.message}`);
      }
    }

    const hash = createHash('sha256')
      .update(`${dto.dateOfBirth}:${dto.timeOfBirth}:${dto.placeOfBirth}`)
      .digest();
    const rashis = ['Mesha (Aries)', 'Vrishabha (Taurus)', 'Mithuna (Gemini)', 'Karka (Cancer)', 'Simha (Leo)', 'Kanya (Virgo)', 'Tula (Libra)', 'Vrishchika (Scorpio)', 'Dhanu (Sagittarius)', 'Makara (Capricorn)', 'Kumbha (Aquarius)', 'Meena (Pisces)'];
    const nakshatras = ['Ashwini', 'Bharani', 'Krittika', 'Rohini', 'Mrigashira', 'Ardra', 'Punarvasu', 'Pushya', 'Ashlesha', 'Magha', 'Swati', 'Anuradha'];

    const rashi = rashis[hash[0] % rashis.length];
    const sunSign = rashis[hash[1] % rashis.length];
    const lagna = rashis[hash[2] % rashis.length];
    const nakshatra = nakshatras[hash[3] % nakshatras.length];
    const isManglik = hash[4] % 4 === 0;

    return {
      provider: 'prokerala_sandbox',
      name: dto.name,
      birthDetails: { ...dto, latitude: lat, longitude: lon },
      nakshatra,
      rashi,
      sunSign,
      lagna,
      manglikStatus: isManglik ? 'Anshik Manglik (Mild)' : 'Non-Manglik',
      planetaryPositions: [
        { planet: 'Sun', sign: sunSign, house: (hash[1] % 12) + 1 },
        { planet: 'Moon', sign: rashi, house: (hash[0] % 12) + 1 },
        { planet: 'Mars', sign: rashis[(hash[2] + 2) % 12], house: (hash[4] % 12) + 1 },
        { planet: 'Jupiter', sign: rashis[(hash[3] + 4) % 12], house: (hash[5] % 12) + 1 },
        { planet: 'Venus', sign: rashis[(hash[0] + 1) % 12], house: (hash[6] % 12) + 1 },
        { planet: 'Saturn', sign: rashis[(hash[2] + 6) % 12], house: (hash[7] % 12) + 1 },
      ],
    };
  }

  async checkCompatibility(dto: CheckCompatibilityDto) {
    if (!this.isMockMode) {
      try {
        const token = await this.getAccessToken();
        const res = await axios.get('https://api.prokerala.com/v2/astrology/kundli-matching', {
          params: {
            ayanamsa: 1,
            girl_coordinates: '28.6139,77.2090',
            girl_dob: `${dto.person1.dateOfBirth}T${dto.person1.timeOfBirth || '12:00'}:00+05:30`,
            boy_coordinates: '28.6139,77.2090',
            boy_dob: `${dto.person2.dateOfBirth}T${dto.person2.timeOfBirth || '12:00'}:00+05:30`,
          },
          headers: { Authorization: `Bearer ${token}` },
          timeout: 10000,
        });
        const data = res.data?.data;
        const totalPoints = Number(data?.guna_milan?.total_points ?? 24);
        return {
          provider: 'prokerala_live',
          person1: dto.person1.name,
          person2: dto.person2.name,
          totalScore: totalPoints,
          maxScore: 36,
          verdict: totalPoints >= 25 ? 'Excellent Match' : totalPoints >= 18 ? 'Good Compatibility' : 'Consult Astrologer for Remedies',
          kootas: data?.guna_milan?.guna || [],
        };
      } catch (err: any) {
        this.logger.warn(`Prokerala live compatibility fallback: ${err.message}`);
      }
    }

    const hash = createHash('sha256')
      .update(`${dto.person1.dateOfBirth}|${dto.person2.dateOfBirth}`)
      .digest();

    const kootas = [
      { name: 'Varna', obtained: hash[0] % 2 === 0 ? 1 : 0, max: 1 },
      { name: 'Vashya', obtained: (hash[1] % 2) + 1, max: 2 },
      { name: 'Tara', obtained: (hash[2] % 3) + 1, max: 3 },
      { name: 'Yoni', obtained: (hash[3] % 3) + 2, max: 4 },
      { name: 'Graha Maitri', obtained: (hash[4] % 4) + 2, max: 5 },
      { name: 'Gana', obtained: (hash[5] % 4) + 3, max: 6 },
      { name: 'Bhakoot', obtained: hash[6] % 2 === 0 ? 7 : 0, max: 7 },
      { name: 'Nadi', obtained: hash[7] % 3 === 0 ? 0 : 8, max: 8 },
    ];
    const totalScore = kootas.reduce((sum, k) => sum + k.obtained, 0);
    const verdict =
      totalScore >= 25
        ? 'Excellent Match — Strong mental & emotional alignment'
        : totalScore >= 18
        ? 'Good Compatibility — Favorable with minor adjustments'
        : 'Challenging Match — Personalized Vedic remedies recommended';

    return {
      provider: 'prokerala_sandbox',
      person1: dto.person1.name,
      person2: dto.person2.name,
      totalScore,
      maxScore: 36,
      verdict,
      kootas,
    };
  }
}
