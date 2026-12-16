import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_shared/flutter_shared.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:permission_handler/permission_handler.dart';
import '../providers/expert_session_provider.dart';

class ExpertCallScreen extends ConsumerStatefulWidget {
  final String userName;
  final String initialSessionType; // AUDIO or VIDEO

  const ExpertCallScreen({
    super.key,
    required this.userName,
    required this.initialSessionType,
  });

  @override
  ConsumerState<ExpertCallScreen> createState() => _ExpertCallScreenState();
}

class _ExpertCallScreenState extends ConsumerState<ExpertCallScreen> {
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

  Future<void> _initAgora(String sessionId, String sessionType) async {
    if (_agoraInitialized) return;
    _agoraInitialized = true;

    final notifier = ref.read(expertSessionProvider.notifier);
    final tokenData = await notifier.fetchAgoraToken(sessionId);
    if (tokenData == null) {
      notifier.emitConnectFailed(sessionId, 'AGORA_TOKEN_FETCH_FAILED');
      return;
    }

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
        appId: tokenData['appId'] as String,
        channelProfile: ChannelProfileType.channelProfileCommunication,
      ));

      engine.registerEventHandler(RtcEngineEventHandler(
        onJoinChannelSuccess: (connection, elapsed) {
          if (mounted) setState(() => _channelId = connection.channelId);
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
        token: tokenData['token'] as String,
        channelId: tokenData['channelName'] as String,
        uid: tokenData['uid'] as int,
        options: const ChannelMediaOptions(),
      );

      if (mounted) setState(() => _engine = engine);
    } catch (_) {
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
    final sessionState = ref.watch(expertSessionProvider);
    final session = sessionState.activeSession;
    final summary = sessionState.lastSummary;
    final sessionType = session?.sessionType ?? widget.initialSessionType;
    final status = session?.status ?? 'CONNECTING';

    if (session != null && !_agoraInitialized) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _initAgora(session.id, sessionType);
      });
    }

    if (summary != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            backgroundColor: AppTheme.midnightSurface,
            title: Text(
              'Call Completed',
              style: GoogleFonts.lora(fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
            ),
            content: Text(
              'Duration: ${_formatTimer(summary['durationSeconds'] as int? ?? 0)}\n'
              'Earned: ₹${((summary['totalBilledRupees'] as num?)?.toDouble() ?? 0.0).toStringAsFixed(2)}',
              style: GoogleFonts.inter(color: AppTheme.textPrimary),
            ),
            actions: [
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AppTheme.goldAccent),
                onPressed: () {
                  ref.read(expertSessionProvider.notifier).dismissSummary();
                  Navigator.pop(ctx);
                  Navigator.pop(context);
                },
                child: const Text('Return to Dashboard', style: TextStyle(color: AppTheme.midnightBackground)),
              ),
            ],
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
          '${sessionType == 'VIDEO' ? 'Video' : 'Audio'} • ${widget.userName}',
          style: GoogleFonts.lora(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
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
                    style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.bold, color: AppTheme.goldAccent),
                  ),
                  Text(
                    '₹${session.totalBilledRupees.toStringAsFixed(2)}',
                    style: GoogleFonts.inter(fontSize: 10, color: AppTheme.success),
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
                                  'Waiting for ${widget.userName} video...',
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
                            radius: 50,
                            backgroundColor: AppTheme.goldAccent.withValues(alpha: 0.15),
                            child: Icon(
                              sessionType == 'VIDEO' ? Icons.videocam : Icons.phone_in_talk,
                              color: AppTheme.goldAccent,
                              size: 44,
                            ),
                          ),
                          const SizedBox(height: 18),
                          Text(
                            widget.userName,
                            style: GoogleFonts.lora(fontSize: 20, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            status == 'ACTIVE'
                                ? 'Live • ₹${session?.rateInRupees.toStringAsFixed(0) ?? '30'}/min'
                                : 'Status: $status',
                            style: GoogleFonts.inter(color: AppTheme.goldAccent),
                          ),
                        ],
                      ),
                    ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              decoration: const BoxDecoration(
                color: AppTheme.midnightSurface,
                border: Border(top: BorderSide(color: AppTheme.midnightBorder)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  IconButton(
                    icon: Icon(_isMuted ? Icons.mic_off : Icons.mic, color: AppTheme.textPrimary),
                    onPressed: () async {
                      final next = !_isMuted;
                      setState(() => _isMuted = next);
                      await _engine?.muteLocalAudioStream(next);
                    },
                  ),
                  IconButton(
                    icon: Icon(_isSpeakerOn ? Icons.volume_up : Icons.volume_off, color: AppTheme.textPrimary),
                    onPressed: () async {
                      final next = !_isSpeakerOn;
                      setState(() => _isSpeakerOn = next);
                      await _engine?.setEnableSpeakerphone(next);
                    },
                  ),
                  if (sessionType == 'VIDEO')
                    IconButton(
                      icon: const Icon(Icons.cameraswitch, color: AppTheme.textPrimary),
                      onPressed: () async => await _engine?.switchCamera(),
                    ),
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: AppTheme.error,
                    child: IconButton(
                      icon: const Icon(Icons.call_end, color: Colors.white),
                      onPressed: () async {
                        await _disposeAgora();
                        await ref.read(expertSessionProvider.notifier).endSession();
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
