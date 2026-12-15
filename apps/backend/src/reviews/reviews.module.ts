import { Module } from '@nestjs/common';
import { PrismaModule } from '../prisma/prisma.module.js';
import { AuthModule } from '../auth/auth.module.js';
import { ReviewsService } from './reviews.service.js';
import { AdminReviewsController, ReviewsController } from './reviews.controller.js';

@Module({
  imports: [PrismaModule, AuthModule],
  controllers: [ReviewsController, AdminReviewsController],
  providers: [ReviewsService],
  exports: [ReviewsService],
})
export class ReviewsModule {}
