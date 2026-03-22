import 'package:flutter/material.dart';

const moodOptions = ['happy', 'calm', 'sad', 'angry', 'tired'];

String moodEmoji(String mood) {
  switch (mood) {
    case 'happy':
      return '😊';
    case 'calm':
      return '😌';
    case 'sad':
      return '😢';
    case 'angry':
      return '😠';
    case 'tired':
      return '😴';
    default:
      return '🙂';
  }
}

String moodLabel(String mood) {
  switch (mood) {
    case 'happy':
      return 'Happy';
    case 'calm':
      return 'Calm';
    case 'sad':
      return 'Sad';
    case 'angry':
      return 'Angry';
    case 'tired':
      return 'Tired';
    default:
      return mood;
  }
}

Color moodColor(String mood) {
  switch (mood) {
    case 'happy':
      return Colors.green;
    case 'calm':
      return Colors.blue;
    case 'sad':
      return Colors.indigo;
    case 'angry':
      return Colors.red;
    case 'tired':
      return Colors.orange;
    default:
      return Colors.grey;
  }
}
