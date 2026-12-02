import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LinkSettings extends ChangeNotifier {
  String quality = 'Automática';
  int fps = 30;
  bool microphone = false;
  bool internalAudio = true;
  bool reconnect = true;
  int get height => quality == '1080p' ? 1080 : 720;
  int get bitrate => quality == '1080p' ? 8000000 : 4000000;
  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    quality = p.getString('quality') ?? quality;
    fps = p.getInt('fps') ?? fps;
    microphone = p.getBool('microphone') ?? false;
    internalAudio = p.getBool('internalAudio') ?? true;
    reconnect = p.getBool('reconnect') ?? true;
    notifyListeners();
  }

  Future<void> save() async {
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setString('quality', quality);
    await p.setInt('fps', fps);
    await p.setBool('microphone', microphone);
    await p.setBool('internalAudio', internalAudio);
    await p.setBool('reconnect', reconnect);
  }
}
