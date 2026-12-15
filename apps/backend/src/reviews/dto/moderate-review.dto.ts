import { ApiPropertyOptional } from '@nestjs/swagger';
import { IsOptional, IsString, MaxLength } from 'class-validator';

export class ModerateReviewDto {
  @ApiPropertyOptional({ maxLength: 500, example: 'Abusive or spam content' })
  @IsOptional()
  @IsString()
  @MaxLength(500)
  reason?: string;
}
