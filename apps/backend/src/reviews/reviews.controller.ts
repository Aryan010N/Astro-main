import {
  Body,
  Controller,
  Delete,
  Get,
  Param,
  Post,
  Query,
  UseGuards,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiResponse, ApiTags } from '@nestjs/swagger';
import { UserRole } from '@prisma/client';
import { ReviewsService } from './reviews.service.js';
import { CreateReviewDto } from './dto/create-review.dto.js';
import { ModerateReviewDto } from './dto/moderate-review.dto.js';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard.js';
import { RolesGuard } from '../auth/guards/roles.guard.js';
import { Roles } from '../auth/decorators/roles.decorator.js';
import { CurrentUser } from '../auth/decorators/current-user.decorator.js';

@ApiTags('Reviews')
@Controller('reviews')
@UseGuards(JwtAuthGuard)
@ApiBearerAuth()
export class ReviewsController {
  constructor(private readonly reviewsService: ReviewsService) {}

  @Post()
  @ApiOperation({ summary: 'Submit a rating and review for a completed consultation session' })
  @ApiResponse({ status: 201, description: 'Review created and expert average rating updated' })
  async createReview(
    @CurrentUser('userId') userId: string,
    @Body() dto: CreateReviewDto,
  ) {
    return this.reviewsService.createReview(userId, dto);
  }

  @Get('me')
  @ApiOperation({ summary: 'Get ratings and reviews for the logged-in expert' })
  @ApiResponse({ status: 200, description: 'Expert rating summary and reviews' })
  async getMyReviews(@CurrentUser('userId') userId: string) {
    return this.reviewsService.getMyExpertReviews(userId);
  }

  @Get('expert/:expertId')
  @ApiOperation({ summary: 'Get public reviews for an expert profile' })
  @ApiResponse({ status: 200, description: 'List of verified reviews for the expert' })
  async getExpertReviews(
    @Param('expertId') expertId: string,
    @Query('limit') limit?: string,
    @Query('offset') offset?: string,
  ) {
    return this.reviewsService.getExpertReviews(
      expertId,
      limit ? Number(limit) : 20,
      offset ? Number(offset) : 0,
    );
  }
}

@ApiTags('Admin Reviews')
@Controller('admin/reviews')
@UseGuards(JwtAuthGuard, RolesGuard)
@Roles(UserRole.ADMIN)
@ApiBearerAuth()
export class AdminReviewsController {
  constructor(private readonly reviewsService: ReviewsService) {}

  @Get()
  @ApiOperation({ summary: 'List all reviews for admin moderation' })
  @ApiResponse({ status: 200, description: 'List of reviews with seeker/expert metadata' })
  async getAdminReviews(@Query('flaggedOnly') flaggedOnly?: string) {
    return this.reviewsService.getAdminReviews(flaggedOnly === 'true');
  }

  @Post(':id/flag')
  @ApiOperation({ summary: 'Flag a review for moderation' })
  @ApiResponse({ status: 200, description: 'Review flagged' })
  async flagReview(@Param('id') id: string, @Body() dto: ModerateReviewDto) {
    return this.reviewsService.flagReview(id, dto?.reason);
  }

  @Delete(':id')
  @ApiOperation({ summary: 'Remove an abusive review and recalculate expert rating' })
  @ApiResponse({ status: 200, description: 'Review removed and rating updated' })
  async removeReview(@Param('id') id: string, @Query('reason') reason?: string) {
    return this.reviewsService.removeReview(id, reason);
  }
}
