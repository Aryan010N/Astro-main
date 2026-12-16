import { Injectable, Logger } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { createHash } from 'crypto';
import agoraToken from 'agora-token';

const { RtcTokenBuilder, RtcRole } = agoraToken as any;

@Injectable()
export class AgoraService {
  private readonly logger = new Logger(AgoraService.name);
  private readonly appId: string;
  private readonly appCertificate: string;

  constructor(private readonly config: ConfigService) {
    this.appId = this.config.get<string>('AGORA_APP_ID') || '';
    this.appCertificate = this.config.get<string>('AGORA_APP_CERTIFICATE') || '';

    if (!this.appId || !this.appCertificate) {
      this.logger.warn('AGORA_APP_ID or AGORA_APP_CERTIFICATE not configured. Call token generation will fail.');
    } else {
      this.logger.log(`AgoraService initialized for App ID: ${this.appId.substring(0, 8)}...`);
    }
  }

  /**
   * Deterministic numeric Agora UID derived from userId UUID so both parties
   * have unique, non-colliding integer UIDs in the same channel.
   */
  deriveUid(userId: string): number {
    const hash = createHash('sha256').update(userId).digest();
    const raw = hash.readUInt32BE(0);
    // Keep strictly positive 31-bit integer (> 0)
    return (raw % 2147483646) + 1;
  }

  /**
   * Generate a short-lived (5 min) single-session RTC token per Section 7A.7.
   */
  generateRtcToken(sessionId: string, userId: string, ttlSeconds = 300) {
    if (!this.appId || !this.appCertificate) {
      throw new Error('Agora credentials (AGORA_APP_ID / AGORA_APP_CERTIFICATE) are not configured');
    }

    const channelName = `astro_${sessionId.replace(/-/g, '').slice(0, 24)}`;
    const uid = this.deriveUid(userId);
    const nowSec = Math.floor(Date.now() / 1000);
    const privilegeExpiredTs = nowSec + ttlSeconds;

    const token = RtcTokenBuilder.buildTokenWithUid(
      this.appId,
      this.appCertificate,
      channelName,
      uid,
      RtcRole.PUBLISHER,
      ttlSeconds,
      privilegeExpiredTs,
    );

    return {
      appId: this.appId,
      channelName,
      token,
      uid,
      expiresAt: new Date(privilegeExpiredTs * 1000).toISOString(),
    };
  }
}
