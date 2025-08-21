class YogaSession {
  final String id;
  final String title;
  final String category;
  final int defaultLoopCount;
  final String tempo;
  final Map<String, String> images;
  final Map<String, String> audio;
  final List<SequenceItem> sequence;

  YogaSession({
    required this.id,
    required this.title,
    required this.category,
    required this.defaultLoopCount,
    required this.tempo,
    required this.images,
    required this.audio,
    required this.sequence,
  });

  factory YogaSession.fromJson(Map<String, dynamic> json) {
    return YogaSession(
      id: json['metadata']['id'] as String,
      title: json['metadata']['title'] as String,
      category: json['metadata']['category'] as String,
      defaultLoopCount: json['metadata']['defaultLoopCount'] as int,
      tempo: json['metadata']['tempo'] as String,
      images: Map<String, String>.from(json['assets']['images']),
      audio: Map<String, String>.from(json['assets']['audio']),
      sequence: (json['sequence'] as List<dynamic>)
          .map((e) => SequenceItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class SequenceItem {
  final String type; // "segment" or "loop"
  final String name;
  final String audioRef;
  final int durationSec;
  final int? iterations; // only for loop
  final bool loopable;
  final List<ScriptCue> script;

  SequenceItem({
    required this.type,
    required this.name,
    required this.audioRef,
    required this.durationSec,
    this.iterations,
    this.loopable = false,
    required this.script,
  });

  factory SequenceItem.fromJson(Map<String, dynamic> json) {
    return SequenceItem(
      type: json['type'] as String,
      name: json['name'] as String,
      audioRef: json['audioRef'] as String,
      durationSec: json['durationSec'] as int,
      iterations: (json['iterations'] is int)
          ? json['iterations'] as int
          : null, // skip {{loopCount}}
      loopable: json['loopable'] ?? false,
      script: (json['script'] as List<dynamic>)
          .map((e) => ScriptCue.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class ScriptCue {
  final String text;
  final int startSec;
  final int endSec;
  final String imageRef;

  ScriptCue({
    required this.text,
    required this.startSec,
    required this.endSec,
    required this.imageRef,
  });

  factory ScriptCue.fromJson(Map<String, dynamic> json) {
    return ScriptCue(
      text: json['text'] as String,
      startSec: json['startSec'] as int,
      endSec: json['endSec'] as int,
      imageRef: json['imageRef'] as String,
    );
  }
}
