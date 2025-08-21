import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:just_audio/just_audio.dart';
import '../models/yoga_session.dart';

class SessionScreen extends StatefulWidget {
  final YogaSession session;
  const SessionScreen({super.key, required this.session});

  @override
  State<SessionScreen> createState() => _SessionScreenState();
}

class _SessionScreenState extends State<SessionScreen> {
  int sequenceIndex = 0;
  int loopCounter = 0;

  final AudioPlayer _narrationPlayer = AudioPlayer();
  final AudioPlayer _bgmPlayer = AudioPlayer();

  StreamSubscription<Duration>? _posSub;
  Duration _elapsed = Duration.zero;
  ScriptCue? _currentCue;
  bool _isPlaying = false;
  bool _hasBgm = false;
  SequenceItem? get _seq {
    if (sequenceIndex < widget.session.sequence.length) {
      return widget.session.sequence[sequenceIndex];
    }
    return null; // safe fallback
  }

  int get _durationSec => _seq?.durationSec ?? 0; // return 0 if null

  @override
  void initState() {
    super.initState();
    _initBgmIfAvailable();
    _startSequence();
  }

  Future<void> _initBgmIfAvailable() async {
    try {
      await _bgmPlayer.setAsset('assets/audio/bgm.mp3');
      await _bgmPlayer.setLoopMode(LoopMode.one);
      await _bgmPlayer.setVolume(0.15);
      _hasBgm = true;
    } catch (_) {
      _hasBgm = false;
    }
    setState(() {});
  }

  Future<void> _startSequence() async {
    if (sequenceIndex >= widget.session.sequence.length) {
      _showCompleteDialog();
      return;
    }

    _elapsed = Duration.zero;
    _currentCue = null;

    final audioPath = widget.session.audio[_seq?.audioRef]!;
    await _narrationPlayer.setAsset('assets/Audio/$audioPath');

    await _posSub?.cancel();
    _posSub = _narrationPlayer.positionStream.listen((pos) {
      setState(() {
        _elapsed = pos;
        final sec = pos.inSeconds;
        _currentCue = _seq?.script.firstWhere(
              (cue) => sec >= cue.startSec && sec < cue.endSec,
          orElse: () => _seq!.script.last,
        );
      });

      if (_elapsed.inSeconds >= _durationSec) {
        _onSequenceFinished();
      }
    });

    await _narrationPlayer.play();
    if (_hasBgm && !_bgmPlayer.playing) await _bgmPlayer.play();
    setState(() => _isPlaying = true);
  }

  Future<void> _onSequenceFinished() async {
    await _narrationPlayer.stop();

    if (_seq!.type == "loop") {
      final maxLoops = _seq!.iterations ?? widget.session.defaultLoopCount;
      if (loopCounter < maxLoops - 1) {
        loopCounter++;
        await _startSequence();
        return;
      } else {
        loopCounter = 0;
      }
    }

    sequenceIndex++;
    await _startSequence();
  }

  Future<void> _togglePlayPause() async {
    if (_isPlaying) {
      await _narrationPlayer.pause();
      if (_hasBgm) await _bgmPlayer.pause();
      setState(() => _isPlaying = false);
    } else {
      await _narrationPlayer.play();
      if (_hasBgm) await _bgmPlayer.play();
      setState(() => _isPlaying = true);
    }
  }

  Future<void> _resumeFromStartOfCurrent() async {
    await _narrationPlayer.seek(Duration.zero);
    if (!_narrationPlayer.playing) {
      await _narrationPlayer.play();
    }
    if (_hasBgm && !_bgmPlayer.playing) await _bgmPlayer.play();
    setState(() => _isPlaying = true);
  }

  Future<void> _next() async {
    await _narrationPlayer.stop();

    // Move to next index safely
    sequenceIndex = (sequenceIndex + 1).clamp(0, widget.session.sequence.length);

    loopCounter = 0;

    // Check if session is finished
    if (sequenceIndex >= widget.session.sequence.length) {
      _showCompleteDialog();
    } else {
      await _startSequence();
    }
  }



  Future<void> _prev() async {
    if (_elapsed.inSeconds > 2) {
      await _resumeFromStartOfCurrent();
      return;
    }
    await _narrationPlayer.stop();
    sequenceIndex =
        (sequenceIndex - 1).clamp(0, widget.session.sequence.length - 1);
    loopCounter = 0;
    await _startSequence();
  }

  @override
  void dispose() {
    _posSub?.cancel();
    _narrationPlayer.dispose();
    _bgmPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final seq = _seq;
    final activeImageRef =
    (_currentCue?.imageRef ?? seq!.script.first.imageRef);
    final imageFile = widget.session.images[activeImageRef]!;
    final elapsedSec = _elapsed.inSeconds;
    final progress = (_durationSec == 0)
        ? 0.0
        : (elapsedSec / _durationSec).clamp(0.0, 1.0);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(
          widget.session.title,
          style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          if (_hasBgm)
            const Padding(
              padding: EdgeInsets.only(right: 12.0),
              child: Icon(Icons.music_note, color: Colors.white),
            ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF4FACFE), Color(0xFF00F2FE)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Column(
          children: [
            const SizedBox(height: 80),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                "Step: ${seq!.name}${seq.type == 'loop' ? ' • Loop ${loopCounter + 1}' : ''}",
                style: GoogleFonts.poppins(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.asset(
                    "assets/Images/$imageFile",
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
            Padding(
              padding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Text(
                _currentCue?.text ?? "",
                style: GoogleFonts.lora(
                  fontSize: 20,
                  fontStyle: FontStyle.italic,
                  height: 1.4,
                  color: Colors.white,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 10,
                      backgroundColor: Colors.white.withOpacity(0.3),
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    "${_format(elapsedSec)} / ${_format(_durationSec)}",
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.only(bottom: 30),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    tooltip: "Previous",
                    iconSize: 36,
                    onPressed: _prev,
                    icon: const Icon(Icons.skip_previous,
                        color: Colors.white),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.blue,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ),
                    onPressed: _togglePlayPause,
                    icon: Icon(_isPlaying ? Icons.pause : Icons.play_arrow),
                    label: Text(_isPlaying ? "Pause" : "Play",
                        style: GoogleFonts.poppins(
                            fontWeight: FontWeight.w600)),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ),
                    onPressed: _resumeFromStartOfCurrent,
                    child: Text("Restart",
                        style: GoogleFonts.poppins(
                            fontWeight: FontWeight.w500)),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: "Next",
                    iconSize: 36,
                    onPressed: _next,
                    icon:
                    const Icon(Icons.skip_next, color: Colors.white),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _format(int sec) {
    final m = (sec ~/ 60).toString().padLeft(2, '0');
    final s = (sec % 60).toString().padLeft(2, '0');
    return "$m:$s";
  }

  void _showCompleteDialog() {
    if (_hasBgm) _bgmPlayer.stop();
    showDialog(
      context: context,
      builder: (_) =>
          AlertDialog(
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16)),
            title: Text(
              "Session Complete 🎉",
              style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
            ),
            content: Text(
              "You finished: ${widget.session.title}",
              style: GoogleFonts.lora(fontSize: 16),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context); // close dialog
                  Navigator.pop(context); // go back to previous screen
                },
                child: Text(
                  "OK",
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.w500,
                    color: Colors.blue,
                  ),
                ),
              ),
            ],
          ),
    );
  }}