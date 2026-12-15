import {
  BadRequestException,
  ConflictException,
  Injectable,
  NotFoundException,
  UnauthorizedException,
} from '@nestjs/common';
import { Prisma, SessionStatus } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service.js';
import { CreateReviewDto } from './dto/create-review.dto.js';

const COMPLETED_STATUSES: SessionStatus[] = [
  SessionStatus.ENDED,
  SessionStatus.FORCE_ENDED,
  SessionStatus.BILLED,
  SessionStatus.SUMMARY_SHOWN,
];

@Injectable()
export class ReviewsService {
  constructor(private readonly prisma: PrismaService) {}

  /**
   * Submit a rating & review for a completed 1:1 consultation session.
   * Enforces: real completed session ownership, single review per session,
   * and atomic recalculation of expert's average rating.
   */
  async createReview(userId: string, dto: CreateReviewDto) {
    const session = await this.prisma.consultationSession.findUnique({
      where: { id: dto.sessionId },
      include: { review: true },
    });

    if (!session) {
      throw new NotFoundException('Consultation session not found');
    }

    if (session.userId !== userId) {
      throw new UnauthorizedException('Only the seeker who participated in this session can review it');
    }

    if (!COMPLETED_STATUSES.includes(session.status)) {
      throw new BadRequestException(
        `Reviews can only be submitted for completed sessions (current status: ${session.status})`,
      );
    }

    if (session.review) {
      throw new ConflictException('You have already submitted a review for this session');
    }

    return this.prisma.$transaction(async (tx) => {
      const review = await tx.sessionReview.create({
        data: {
          sessionId: dto.sessionId,
          userId,
          expertId: session.expertId,
          rating: dto.rating,
          comment: dto.comment?.trim() || null,
        },
        include: {
          user: { select: { id: true, name: true } },
        },
      });

      const stats = await this.recalculateExpertRating(tx, session.expertId);

      return {
        ...this.serializeReview(review),
        expertRating: stats.rating,
        expertTotalReviews: stats.totalReviews,
      };
    });
  }

  /**
   * Public/user-facing list of non-removed reviews for an expert profile.
   */
  async getExpertReviews(expertId: string, limit = 20, offset = 0) {
    const expert = await this.prisma.expertProfile.findUnique({
      where: { id: expertId },
      select: { id: true, name: true, rating: true, totalReviews: true },
    });

    if (!expert) {
      throw new NotFoundException('Expert profile not found');
    }

    const reviews = await this.prisma.sessionReview.findMany({
      where: { expertId, isRemoved: false },
      include: {
        user: { select: { id: true, name: true } },
      },
      orderBy: { createdAt: 'desc' },
      take: limit,
      skip: offset,
    });

    return {
      expertId: expert.id,
      averageRating: expert.rating,
      totalReviews: expert.totalReviews,
      reviews: reviews.map((r) => this.serializeReview(r)),
    };
  }

  /**
   * Expert-facing view of their own ratings and reviews.
   */
  async getMyExpertReviews(expertUserId: string) {
    const expert = await this.prisma.expertProfile.findUnique({
      where: { userId: expertUserId },
      select: { id: true, rating: true, totalReviews: true },
    });

    if (!expert) {
      throw new NotFoundException('Expert profile not found');
    }

    const reviews = await this.prisma.sessionReview.findMany({
      where: { expertId: expert.id, isRemoved: false },
      include: {
        user: { select: { id: true, name: true } },
      },
      orderBy: { createdAt: 'desc' },
      take: 50,
    });

    return {
      expertId: expert.id,
      averageRating: expert.rating,
      totalReviews: expert.totalReviews,
      reviews: reviews.map((r) => this.serializeReview(r)),
    };
  }

  /**
   * Admin moderation queue: list all reviews (optionally filtered to flagged).
   */
  async getAdminReviews(flaggedOnly = false) {
    const reviews = await this.prisma.sessionReview.findMany({
      where: flaggedOnly ? { isFlagged: true } : undefined,
      include: {
        user: { select: { id: true, name: true, phoneNumber: true } },
        expert: { select: { id: true, name: true } },
        session: { select: { id: true, endedAt: true, durationSeconds: true } },
      },
      orderBy: { createdAt: 'desc' },
      take: 100,
    });

    return reviews.map((r) => ({
      id: r.id,
      sessionId: r.sessionId,
      rating: r.rating,
      comment: r.comment,
      isFlagged: r.isFlagged,
      flagReason: r.flagReason,
      isRemoved: r.isRemoved,
      removedReason: r.removedReason,
      createdAt: r.createdAt.toISOString(),
      user: r.user,
      expert: r.expert,
      session: r.session,
    }));
  }

  async flagReview(reviewId: string, reason?: string) {
    const existing = await this.prisma.sessionReview.findUnique({ where: { id: reviewId } });
    if (!existing) throw new NotFoundException('Review not found');

    return this.prisma.sessionReview.update({
      where: { id: reviewId },
      data: {
        isFlagged: true,
        flagReason: reason || 'Flagged for moderation review',
      },
    });
  }

  /**
   * Remove an abusive review (soft-delete) and recalculate the expert's rating.
   */
  async removeReview(reviewId: string, reason?: string) {
    const existing = await this.prisma.sessionReview.findUnique({ where: { id: reviewId } });
    if (!existing) throw new NotFoundException('Review not found');

    return this.prisma.$transaction(async (tx) => {
      const updated = await tx.sessionReview.update({
        where: { id: reviewId },
        data: {
          isRemoved: true,
          isFlagged: true,
          removedReason: reason || 'Removed by administrator',
        },
      });

      const stats = await this.recalculateExpertRating(tx, existing.expertId);

      return {
        review: updated,
        expertRating: stats.rating,
        expertTotalReviews: stats.totalReviews,
      };
    });
  }

  private async recalculateExpertRating(tx: Prisma.TransactionClient, expertId: string) {
    const agg = await tx.sessionReview.aggregate({
      where: { expertId, isRemoved: false },
      _avg: { rating: true },
      _count: { rating: true },
    });

    const totalReviews = agg._count.rating;
    const rating = totalReviews > 0 && agg._avg.rating !== null
      ? Number(agg._avg.rating.toFixed(2))
      : 5.0;

    await tx.expertProfile.update({
      where: { id: expertId },
      data: { rating, totalReviews },
    });

    return { rating, totalReviews };
  }

  private serializeReview(review: any) {
    return {
      id: review.id,
      sessionId: review.sessionId,
      expertId: review.expertId,
      rating: review.rating,
      comment: review.comment,
      authorName: review.user?.name || 'Verified Seeker',
      createdAt: review.createdAt.toISOString(),
    };
  }
}
