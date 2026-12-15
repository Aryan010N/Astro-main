import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { IsInt, IsNotEmpty, IsOptional, IsString, IsUUID, Max, MaxLength, Min } from 'class-validator';

export class CreateReviewDto {
  @ApiProperty({ description: 'Completed consultation session ID' })
  @IsNotEmpty()
  @IsUUID()
  sessionId!: string;

  @ApiProperty({ minimum: 1, maximum: 5, example: 5 })
  @IsInt()
  @Min(1)
  @Max(5)
  rating!: number;

  @ApiPropertyOptional({ maxLength: 1000, example: 'Very accurate reading and calm guidance.' })
  @IsOptional()
  @IsString()
  @MaxLength(1000)
  comment?: string;
}
