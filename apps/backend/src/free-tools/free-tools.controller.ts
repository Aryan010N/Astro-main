import { Body, Controller, Get, Post, Query } from '@nestjs/common';
import { ApiOperation, ApiResponse, ApiTags } from '@nestjs/swagger';
import { FreeToolsService } from './free-tools.service.js';
import {
  CheckCompatibilityDto,
  DailyHoroscopeQueryDto,
  GenerateKundliDto,
} from './dto/free-tools.dto.js';

@ApiTags('Free Tools (Acquisition Funnel)')
@Controller('free-tools')
export class FreeToolsController {
  constructor(private readonly freeToolsService: FreeToolsService) {}

  @Get('horoscope/daily')
  @ApiOperation({ summary: 'Get free daily horoscope by zodiac sign (no login required)' })
  @ApiResponse({ status: 200, description: 'Daily horoscope prediction + paid chat CTA' })
  async getDailyHoroscope(@Query() query: DailyHoroscopeQueryDto) {
    return this.freeToolsService.getDailyHoroscope(query.sign);
  }

  @Post('kundli')
  @ApiOperation({ summary: 'Generate free Kundli / birth chart summary (no login required)' })
  @ApiResponse({ status: 200, description: 'Kundli summary with planetary placements + paid chat CTA' })
  async generateKundli(@Body() dto: GenerateKundliDto) {
    return this.freeToolsService.generateKundli(dto);
  }

  @Post('compatibility')
  @ApiOperation({ summary: 'Calculate Ashtakoot compatibility score (no login required)' })
  @ApiResponse({ status: 200, description: 'Compatibility score out of 36 + paid chat CTA' })
  async checkCompatibility(@Body() dto: CheckCompatibilityDto) {
    return this.freeToolsService.checkCompatibility(dto);
  }
}
