import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { Type } from 'class-transformer';
import {
  IsIn,
  IsNotEmpty,
  IsNumber,
  IsOptional,
  IsString,
  Matches,
  Max,
  Min,
  ValidateNested,
} from 'class-validator';

export const ZODIAC_SIGNS = [
  'aries',
  'taurus',
  'gemini',
  'cancer',
  'leo',
  'virgo',
  'libra',
  'scorpio',
  'sagittarius',
  'capricorn',
  'aquarius',
  'pisces',
] as const;

export class DailyHoroscopeQueryDto {
  @ApiProperty({ enum: ZODIAC_SIGNS, example: 'aries' })
  @IsNotEmpty()
  @IsString()
  @IsIn(ZODIAC_SIGNS)
  sign!: string;
}

export class GenerateKundliDto {
  @ApiProperty({ example: 'Aarav Sharma' })
  @IsNotEmpty()
  @IsString()
  name!: string;

  @ApiProperty({ example: '1996-08-15', description: 'Date of birth in YYYY-MM-DD format' })
  @IsNotEmpty()
  @Matches(/^\d{4}-\d{2}-\d{2}$/, { message: 'dateOfBirth must be YYYY-MM-DD' })
  dateOfBirth!: string;

  @ApiProperty({ example: '14:30', description: 'Time of birth in HH:mm (24h) format' })
  @IsNotEmpty()
  @Matches(/^\d{2}:\d{2}$/, { message: 'timeOfBirth must be HH:mm' })
  timeOfBirth!: string;

  @ApiProperty({ example: 'New Delhi, India' })
  @IsNotEmpty()
  @IsString()
  placeOfBirth!: string;

  @ApiPropertyOptional({ example: 28.6139 })
  @IsOptional()
  @IsNumber()
  @Min(-90)
  @Max(90)
  latitude?: number;

  @ApiPropertyOptional({ example: 77.209 })
  @IsOptional()
  @IsNumber()
  @Min(-180)
  @Max(180)
  longitude?: number;
}

export class CompatibilityPersonDto {
  @ApiProperty({ example: 'Aarav' })
  @IsNotEmpty()
  @IsString()
  name!: string;

  @ApiProperty({ example: '1996-08-15' })
  @IsNotEmpty()
  @Matches(/^\d{4}-\d{2}-\d{2}$/, { message: 'dateOfBirth must be YYYY-MM-DD' })
  dateOfBirth!: string;

  @ApiPropertyOptional({ example: '14:30' })
  @IsOptional()
  @IsString()
  timeOfBirth?: string;

  @ApiPropertyOptional({ example: 'New Delhi' })
  @IsOptional()
  @IsString()
  placeOfBirth?: string;
}

export class CheckCompatibilityDto {
  @ApiProperty({ type: CompatibilityPersonDto })
  @ValidateNested()
  @Type(() => CompatibilityPersonDto)
  person1!: CompatibilityPersonDto;

  @ApiProperty({ type: CompatibilityPersonDto })
  @ValidateNested()
  @Type(() => CompatibilityPersonDto)
  person2!: CompatibilityPersonDto;
}
