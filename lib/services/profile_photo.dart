import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'api_client.dart';

/// The profile photo. It is saved in the database through the API and a copy
/// is kept on the phone so it shows instantly (and offline).
class ProfilePhoto extends ChangeNotifier {
  ProfilePhoto._();
  static final ProfilePhoto instance = ProfilePhoto._();

  final ApiClient _api = ApiClient.instance;

  String _key = '';
  File? _file;
  File? get file => _file;

  static String _keyFor(String email) =>
      email.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '_');

  String get _prefix => 'profile_${_key}_';

  /// Call when a user logs in or the app starts. [serverVersion] is the
  /// photo's date from the API (null when the account has no photo).
  Future<void> load(String email, String? serverVersion) async {
    _key = _keyFor(email);
    _file = await _find();
    notifyListeners();
    await _sync(serverVersion);
  }

  /// Call on log out. The copy stays on the phone for the next log in.
  void unload() {
    _key = '';
    _file = null;
    notifyListeners();
  }

  Future<List<File>> _matches() async {
    if (_key.isEmpty) return [];
    final dir = await getApplicationDocumentsDirectory();
    final list = dir
        .listSync()
        .whereType<File>()
        .where((f) => f.uri.pathSegments.last.startsWith(_prefix))
        .toList()
      ..sort((a, b) => a.path.compareTo(b.path));
    return list;
  }

  Future<File?> _find() async {
    final list = await _matches();
    return list.isEmpty ? null : list.last;
  }

  Future<void> _deleteAll() async {
    for (final f in await _matches()) {
      try {
        await f.delete();
      } catch (_) {}
    }
  }

  /// Makes the copy on the phone match the photo on the server.
  Future<void> _sync(String? version) async {
    if (_key.isEmpty) return;
    final key = _key;

    if (version == null) {
      if (_file != null) {
        await _deleteAll();
        _file = null;
        notifyListeners();
      }
      return;
    }

    final stamp = DateTime.parse(version).millisecondsSinceEpoch;
    if (_file != null &&
        _file!.uri.pathSegments.last == '$_prefix$stamp.jpg') {
      return; // already up to date
    }

    try {
      final data = await _api.get('/profile/photo');
      final photo = data['photo'] as String?;
      if (photo == null || key != _key) return;
      _file = await _save(base64Decode(photo), stamp);
      notifyListeners();
    } catch (_) {
      // Offline: keep showing the copy that is already on the phone.
    }
  }

  Future<File> _save(List<int> bytes, int stamp) async {
    final dir = await getApplicationDocumentsDirectory();
    final target = File('${dir.path}/$_prefix$stamp.jpg');
    await target.writeAsBytes(bytes);
    for (final old in await _matches()) {
      if (old.path != target.path) {
        try {
          await old.delete();
        } catch (_) {}
      }
    }
    return target;
  }

  /// Opens the gallery or camera and uploads a small copy of the picture.
  Future<void> pick(ImageSource source) async {
    if (_key.isEmpty) return;
    final picked = await ImagePicker().pickImage(
      source: source,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 80,
    );
    if (picked == null) return;

    final bytes = await picked.readAsBytes();
    final data = await _api.put('/profile/photo', {'photo': base64Encode(bytes)});
    final stamp =
        DateTime.parse(data['avatar_updated_at'] as String).millisecondsSinceEpoch;
    _file = await _save(bytes, stamp);
    notifyListeners();
  }

  Future<void> remove() async {
    await _api.delete('/profile/photo');
    await _deleteAll();
    _file = null;
    notifyListeners();
  }
}
