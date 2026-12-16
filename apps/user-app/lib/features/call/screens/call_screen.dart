import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../../core/theme/app_theme.dart';
import '../../chat/providers/session_provider.dart';
import '../../chat/widgets/session_summary_dialog.dart';

class CallScreen extends ConsumerStatefulWidget {
  final String expertName;
  final String initialSessionType; // AUDIO or VIDEO

  const CallScreen({
    super.key,
    required this.expertName,
    required this.initialSessionType,
  });

  @override
  ConsumerState<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends ConsumerState<CallScreen> {
  RtcEngine? _engine;
  bool _agoraInitialized = false;
  bool _isMuted = false;
  bool _isSpeakerOn = true;
  int? _remoteUid;
  String? _channelId;

  @override
  void dispose() {
    _disposeAgora();
    super.dispose();
  }

  Future<void> _disposeAgora() async {
    try {
      await _engine?.leaveChannel();
      await _engine?.release();
    } catch (_) {}
    _engine = null;
  }

  Future<void> _initAgoraForSession(String sessionId, String sessionType) async {
    if (_agoraInitialized) return;
    _agoraInitialized = true;

    final notifier = ref.read(sessionProvider.notifier);
    final tokenData = await notifier.fetchAgoraToken(sessionId);
    if (tokenData == null) {
      notifier.emitConnectFailed(sessionId, 'AGORA_TOKEN_FETCH_FAILED');
      return;
    }

    final appId = tokenData['appId'] as String;
    final channelName = tokenData['channelName'] as String;
    final token = tokenData['token'] as String;
    final uid = tokenData['uid'] as int;

    // On Web or headless test environments, native Agora C++ engine is skipped
    if (kIsWeb) {
      notifier.emitMediaConnected(sessionId);
      return;
    }

    try {
      final micStatus = await Permission.microphone.request();
      if (!micStatus.isGranted) {
        notifier.emitConnectFailed(sessionId, 'MICROPHONE_PERMISSION_DENIED');
        return;
      }
      if (sessionType == 'VIDEO') {
        final camStatus = await Permission.camera.request();
        if (!camStatus.isGranted) {
          notifier.emitConnectFailed(sessionId, 'CAMERA_PERMISSION_DENIED');
          return;
        }
      }

      final engine = createAgoraRtcEngine();
      await engine.initialize(RtcEngineContext(
        appId: appId,
        channelProfile: ChannelProfileType.channelProfileCommunication,
      ));

      engine.registerEventHandler(RtcEngineEventHandler(
        onJoinChannelSuccess: (connection, elapsed) {
          if (mounted) {
            setState(() => _channelId = connection.channelId);
          }
          notifier.emitMediaConnected(sessionId);
        },
        onUserJoined: (connection, remoteUid, elapsed) {
          if (mounted) setState(() => _remoteUid = remoteUid);
        },
        onUserOffline: (connection, remoteUid, reason) {
          if (mounted) setState(() => _remoteUid = null);
        },
        onError: (err, msg) {
          notifier.emitConnectFailed(sessionId, 'AGORA_ERROR_$err');
        },
      ));

      if (sessionType == 'VIDEO') {
        await engine.enableVideo();
        await engine.startPreview();
      } else {
        await engine.enableAudio();
      }

      await engine.setEnableSpeakerphone(_isSpeakerOn);
      await engine.joinChannel(
        token: token,
        channelId: channelName,
        uid: uid,
        options: const ChannelMediaOptions(),
      );

      if (mounted) {
        setState(() => _engine = engine);
      }
    } catch (e) {
      notifier.emitConnectFailed(sessionId, 'AGORA_INIT_EXCEPTION');
    }
  }

  String _formatTimer(int totalSeconds) {
    final m = totalSeconds ~/ 60;
    final s = totalSeconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final sessionState = ref.watch(sessionProvider);
    final session = sessionState.currentSession;
    final summary = sessionState.lastSummary;
    final sessionType = session?.sessionType ?? widget.initialSessionType;
    final status = session?.status ?? 'REQUESTED';

    // Once expert accepts (status -> CONNECTING), fetch Agora token & join media channel
    if (session != null && status == 'CONNECTING' && !_agoraInitialized) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _initAgoraForSession(session.id, sessionType);
      });
    }

    if (summary != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => SessionSummaryDialog(
            summary: summary,
            onDismiss: () {
              ref.read(sessionProvider.notifier).clearSummary();
              Navigator.of(context).pop();
              Navigator.of(context).pop();
            },
          ),
        );
      });
    }

    return Scaffold(
      backgroundColor: AppTheme.midnightBackground,
      appBar: AppBar(
        backgroundColor: AppTheme.midnightSurface,
        elevation: 0,
        title: Text(
          '${sessionType == 'VIDEO' ? 'Video' : 'Audio'} Call • ${widget.expertName}',
          style: GoogleFonts.lora(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppTheme.textPrimary,
          ),
        ),
        actions: [
          if (session != null)
            Container(
              margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppTheme.midnightBackground,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.goldAccent.withValues(alpha: 0.5)),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _formatTimer(session.durationSeconds),
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.goldAccent,
                    ),
                  ),
                  Text(
                    '₹${session.totalBilledRupees.toStringAsFixed(2)}',
                    style: GoogleFonts.inter(fontSize: 10, color: AppTheme.textMuted),
                  ),
                ],
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: sessionType == 'VIDEO' && _engine != null && !kIsWeb
                  ? Stack(
                      children: [
                        Center(
                          child: _remoteUid != null && _channelId != null
                              ? AgoraVideoView(
                                  controller: VideoViewController.remote(
                                    rtcEngine: _engine!,
                                    canvas: VideoCanvas(uid: _remoteUid),
                                    connection: RtcConnection(channelId: _channelId!),
                                  ),
                                )
                              : Text(
                                  'Waiting for ${widget.expertName} video...',
                                  style: GoogleFonts.inter(color: AppTheme.textMuted),
                                ),
                        ),
                        Positioned(
                          right: 16,
                          top: 16,
                          width: 110,
                          height: 150,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: AgoraVideoView(
                              controller: VideoViewController(
                                rtcEngine: _engine!,
                                canvas: const VideoCanvas(uid: 0),
                              ),
                            ),
                          ),
                        ),
                      ],
                    )
                  : Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CircleAvatar(
                            radius: 52,
                            backgroundColor: AppTheme.goldAccent.withValues(alpha: 0.15),
                            child: Icon(
                              sessionType == 'VIDEO' ? Icons.videocam : Icons.phone_in_talk,
                              color: AppTheme.goldAccent,
                              size: 46,
                            ),
                          ),
                          const SizedBox(height: 20),
                          Text(
                            widget.expertName,
                            style: GoogleFonts.lora(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            status == 'ACTIVE'
                                ? 'Connected • ₹${session?.rateInRupees.toStringAsFixed(0) ?? '30'}/min'
                                : status == 'CONNECT_FAILED'
                                    ? 'Connection failed (Zero charges)'
                                    : 'Status: $status',
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              color: status == 'CONNECT_FAILED'
                                  ? AppTheme.error
                                  : AppTheme.goldAccent,
                            ),
                          ),
                        ],
                      ),
                    ),
            ),

            // Call Control Bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              decoration: const BoxDecoration(
                color: AppTheme.midnightSurface,
                border: Border(top: BorderSide(color: AppTheme.midnightBorder)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (sessionType == 'VIDEO' && status == 'ACTIVE' && session != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.goldAccent,
                          side: const BorderSide(color: AppTheme.goldAccent),
                        ),
                        icon: const Icon(Icons.phone_forwarded, size: 18),
                        label: const Text('Downgrade to Audio-Only'),
                        onPressed: () async {
                          await _engine?.disableVideo();
                          ref.read(sessionProvider.notifier).downgradeToAudio(session.id);
                        },
                      ),
                    ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildCircleAction(
                        icon: _isMuted ? Icons.mic_off : Icons.mic,
                        label: _isMuted ? 'Unmute' : 'Mute',
                        active: _isMuted,
                        onTap: () async {
                          final next = !_isMuted;
                          setState(() => _isMuted = next);
                          await _engine?.muteLocalAudioStream(next);
                        },
                      ),
                      _buildCircleAction(
                        icon: _isSpeakerOn ? Icons.volume_up : Icons.volume_off,
                        label: 'Speaker',
                        active: _isSpeakerOn,
                        onTap: () async {
                          final next = !_isSpeakerOn;
                          setState(() => _isSpeakerOn = next);
                          await _engine?.setEnableSpeakerphone(next);
                        },
                      ),
                      if (sessionType == 'VIDEO')
                        _buildCircleAction(
                          icon: Icons.cameraswitch,
                          label: 'Flip',
                          onTap: () async {
                            await _engine?.switchCamera();
                          },
                        ),
                      _buildCircleAction(
                        icon: Icons.call_end,
                        label: 'End',
                        color: AppTheme.error,
                        onTap: () async {
                          await _disposeAgora();
                          await ref.read(sessionProvider.notifier).endSession();
                          if (status != 'ACTIVE' && context.mounted) {
                            Navigator.of(context).pop();
                          }
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCircleAction({
    required IconData icon,
    required String label,
    Color? color,
    bool active = false,
    required VoidCallback onTap,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(30),
          child: CircleAvatar(
            radius: 26,
            backgroundColor: color ?? (active ? AppTheme.goldAccent : AppTheme.midnightBackground),
            child: Icon(
              icon,
              color: color != null
                  ? Colors.white
                  : (active ? AppTheme.midnightBackground : AppTheme.textPrimary),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: GoogleFonts.inter(fontSize: 11, color: AppTheme.textSecondary),
        ),
      ],
    );
  }
}
