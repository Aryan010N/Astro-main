import { Injectable } from '@nestjs/common';
import { RedisService } from '../redis/redis.service.js';
import { CheckCompatibilityDto, GenerateKundliDto } from './dto/free-tools.dto.js';
import { ProkeralaApiService } from './prokerala-api.service.js';

@Injectable()
export class FreeToolsService {
  constructor(
    private readonly prokerala: ProkeralaApiService,
    private readonly redis: RedisService,
  ) {}

  async getDailyHoroscope(sign: string) {
    const today = new Date().toISOString().slice(0, 10);
    const cacheKey = `freetools:horoscope:${sign.toLowerCase()}:${today}`;
    const cached = await this.redis.get(cacheKey);
    if (cached) {
      return JSON.parse(cached);
    }

    const result = await this.prokerala.fetchDailyHoroscope(sign, today);
    const response = {
      ...result,
      cta: {
        title: 'Want personalized guidance for today?',
        subtitle: 'Chat 1:1 with a verified Vedic astrologer starting at ₹15/min.',
        actionLabel: 'Chat with an Astrologer',
        targetExpertise: 'Vedic',
      },
    };

    // Cache for 6 hours to preserve API free-tier quota
    await this.redis.set(cacheKey, JSON.stringify(response), 21600);
    return response;
  }

  async generateKundli(dto: GenerateKundliDto) {
    const result = await this.prokerala.generateKundli(dto);
    return {
      ...result,
      cta: {
        title: 'Unlock a deep-dive Kundli reading',
        subtitle: 'Discuss your Dasha periods, career, and remedies live with an expert.',
        actionLabel: 'Consult a Kundli Expert',
        targetExpertise: 'Kundali',
      },
    };
  }

  async checkCompatibility(dto: CheckCompatibilityDto) {
    const result = await this.prokerala.checkCompatibility(dto);
    return {
      ...result,
      cta: {
        title: 'Have questions about your compatibility?',
        subtitle: 'Get a complete Ashtakoot & Manglik analysis from a relationship astrologer.',
        actionLabel: 'Talk to a Match-Making Expert',
        targetExpertise: 'Kundali',
      },
    };
  }
}
