package com.cloudwebrtc.webrtc;

import android.media.AudioAttributes;
import android.media.AudioFormat;
import android.media.AudioPlaybackCaptureConfiguration;
import android.media.AudioRecord;
import android.media.projection.MediaProjection;
import android.os.Build;
import android.util.Log;
import java.nio.ByteBuffer;

/** ScreenLink extension: permitted app playback -> WebRTC external PCM input. */
public final class PlaybackCapture {
    public static volatile MediaProjection projection;
    public static volatile boolean enabled;
    private static AudioRecord recorder;
    private static int rate;
    private static int channels;
    private PlaybackCapture() {}
    public static synchronized long onBuffer(ByteBuffer buffer, int format, int count, int sampleRate, int bytesRead, long timestamp) {
        if (!enabled || projection == null || Build.VERSION.SDK_INT < 29) return timestamp;
        try {
            if (recorder == null || rate != sampleRate || channels != count) {
                release();
                int mask = count == 2 ? AudioFormat.CHANNEL_IN_STEREO : AudioFormat.CHANNEL_IN_MONO;
                AudioPlaybackCaptureConfiguration config = new AudioPlaybackCaptureConfiguration.Builder(projection)
                    .addMatchingUsage(AudioAttributes.USAGE_MEDIA).addMatchingUsage(AudioAttributes.USAGE_GAME).addMatchingUsage(AudioAttributes.USAGE_UNKNOWN).build();
                recorder = new AudioRecord.Builder()
                    .setAudioFormat(new AudioFormat.Builder().setEncoding(AudioFormat.ENCODING_PCM_16BIT).setSampleRate(sampleRate).setChannelMask(mask).build())
                    .setBufferSizeInBytes(Math.max(buffer.capacity() * 4, AudioRecord.getMinBufferSize(sampleRate, mask, AudioFormat.ENCODING_PCM_16BIT)))
                    .setAudioPlaybackCaptureConfig(config).build();
                recorder.startRecording(); rate = sampleRate; channels = count;
                Log.i("ScreenLinkAudio", "Playback capture started: " + sampleRate + " Hz, " + count + " channel(s)");
            }
            buffer.clear();
            int read = recorder.read(buffer, buffer.capacity(), AudioRecord.READ_BLOCKING);
            if (read < 0) read = 0;
            buffer.position(read);
            while (buffer.hasRemaining()) buffer.put((byte) 0);
            buffer.rewind(); return System.nanoTime();
        } catch (Exception e) {
            Log.e("ScreenLinkAudio", "Playback capture failed", e);
            buffer.clear(); while (buffer.hasRemaining()) buffer.put((byte) 0); buffer.rewind(); return 0;
        }
    }
    private static void release() {
        if (recorder != null) { try { recorder.stop(); } catch (Exception ignored) {} recorder.release(); recorder = null; }
    }
    public static synchronized void stop() { enabled = false; projection = null; release(); }
}
