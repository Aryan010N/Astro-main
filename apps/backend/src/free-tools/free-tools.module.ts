import { Module } from '@nestjs/common';
import { ConfigModule } from '@nestjs/config';
import { RedisModule } from '../redis/redis.module.js';
import { FreeToolsController } from './free-tools.controller.js';
import { FreeToolsService } from './free-tools.service.js';
import { ProkeralaApiService } from './prokerala-api.service.js';

@Module({
  imports: [ConfigModule, RedisModule],
  controllers: [FreeToolsController],
  providers: [FreeToolsService, ProkeralaApiService],
  exports: [FreeToolsService],
})
export class FreeToolsModule {}
