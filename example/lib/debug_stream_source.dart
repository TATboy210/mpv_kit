// Stream sources served to mpv through Mpv.registerStreamProtocol. Two sources
// exercise the bridge: an in-memory WAV tone (MpvMemoryStreamSource) and a
// seekable file reader (a custom MpvStreamSource). Pure Dart, no Flutter, so
// the WAV builder can be unit tested.
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:mpv_kit_video/mpv_kit_video.dart';

/// Protocol name registered for the in-memory tone.
const toneProtocol = 'dbgtone';

/// Protocol name registered for file reads; the rest of the URI is a path.
const fileProtocol = 'dbgfile';

/// Sample rate of the generated tone, in Hz.
const toneSampleRate = 8000;

/// Length of the generated tone, in seconds.
const toneSeconds = 4;

/// Tone frequency in Hz. Low on purpose: a lower pitch is less piercing.
const toneHz = 330.0;

/// Peak amplitude as a fraction of full scale, so the tone is not loud.
const toneAmplitude = 0.3;

/// Size of a canonical RIFF/WAVE header with a PCM fmt chunk.
const wavHeaderBytes = 44;

/// Built once and shared: each open gets a view over the same bytes.
final Uint8List _toneWav = buildToneWav();

/// Builds a mono 16-bit PCM WAV containing a sine tone.
///
/// Layout (little-endian, RIFF/WAVE, canonical 44-byte header):
/// `RIFF size WAVE`, `fmt ` chunk (PCM, 1 channel, sample rate, byte rate,
/// block align, bits per sample), then `data` chunk with the samples.
Uint8List buildToneWav() {
  const sampleCount = toneSampleRate * toneSeconds;
  const dataBytes = sampleCount * 2; // 2 bytes per 16-bit sample
  const bytesPerSecond = toneSampleRate * 2; // mono, so block align is 2
  final data = ByteData(wavHeaderBytes + dataBytes);

  void writeTag(int offset, String tag) {
    for (var i = 0; i < 4; i++) {
      data.setUint8(offset + i, tag.codeUnitAt(i));
    }
  }

  writeTag(0, 'RIFF');
  // RIFF size counts everything after this field: 36 header bytes + data.
  data.setUint32(4, 36 + dataBytes, Endian.little);
  writeTag(8, 'WAVE');
  writeTag(12, 'fmt ');
  data.setUint32(16, 16, Endian.little); // fmt chunk size for PCM
  data.setUint16(20, 1, Endian.little); // audio format 1 = PCM
  data.setUint16(22, 1, Endian.little); // channels: mono
  data.setUint32(24, toneSampleRate, Endian.little);
  data.setUint32(28, bytesPerSecond, Endian.little);
  data.setUint16(32, 2, Endian.little); // block align
  data.setUint16(34, 16, Endian.little); // bits per sample
  writeTag(36, 'data');
  data.setUint32(40, dataBytes, Endian.little);

  for (var i = 0; i < sampleCount; i++) {
    final sample = math.sin(2 * math.pi * toneHz * i / toneSampleRate);
    data.setInt16(
      wavHeaderBytes + i * 2,
      (sample * toneAmplitude * 32767).round(),
      Endian.little,
    );
  }
  return data.buffer.asUint8List();
}

/// Opener for [toneProtocol]: every open gets a fresh in-memory source, so a
/// replay starts from the beginning.
MpvStreamSource? openDebugTone(String uri) => MpvMemoryStreamSource(_toneWav);

/// [MpvStreamSource] over a file opened with [RandomAccessFile]. Seekable, so
/// containers whose index sits at the end of the file still open.
final class FileStreamSource implements MpvStreamSource {
  FileStreamSource._(this._file, this._length);

  final RandomAccessFile _file;
  final int _length;

  /// Opens [path]. The length is read once up front because mpv asks for the
  /// size before it reads.
  static Future<FileStreamSource> open(String path) async {
    final file = await File(path).open();
    final length = await file.length();
    return FileStreamSource._(file, length);
  }

  @override
  int get size => _length;

  @override
  Future<Uint8List> read(int maxBytes) => _file.read(maxBytes);

  @override
  Future<int> seek(int offset) async {
    await _file.setPosition(offset);
    return offset;
  }

  @override
  Future<void> close() => _file.close();
}

/// Opener for [fileProtocol]: the text after `dbgfile://` is a local path.
/// A missing file returns null, which mpv reports as `loadingFailed`.
Future<MpvStreamSource?> openDebugFile(String uri) async {
  const prefixLength = fileProtocol.length + 3; // "://"
  if (uri.length <= prefixLength) return null;
  final path = uri.substring(prefixLength);
  if (!File(path).existsSync()) return null;
  return FileStreamSource.open(path);
}
