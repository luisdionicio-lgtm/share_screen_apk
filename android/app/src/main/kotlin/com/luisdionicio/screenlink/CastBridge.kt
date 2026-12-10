package com.luisdionicio.screenlink

import androidx.mediarouter.app.MediaRouteChooserDialogFragment
import com.google.android.gms.cast.MediaInfo
import com.google.android.gms.cast.MediaLoadRequestData
import com.google.android.gms.cast.MediaMetadata
import com.google.android.gms.cast.framework.CastContext
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/** Uses the TV's built-in Cast receiver, never the legacy ScreenLink receiver. */
class CastBridge(private val activity: MainActivity) {
    private fun context(): CastContext = CastContext.getSharedInstance(activity)
    private fun client() = context().sessionManager.currentCastSession?.remoteMediaClient
        ?: throw IllegalStateException("Primero conecta una TV con Google Cast")
    fun handle(call: MethodCall, result: MethodChannel.Result): Boolean {
        when (call.method) {
            "castChoose" -> {
                val cast = context()
                if (activity.supportFragmentManager.findFragmentByTag("screenlink-cast") == null) {
                    MediaRouteChooserDialogFragment().apply { routeSelector = requireNotNull(cast.mergedSelector) { "No hay selector Cast disponible" } }
                        .show(activity.supportFragmentManager, "screenlink-cast")
                }
                result.success(null)
            }
            "castStatus" -> {
                val session = context().sessionManager.currentCastSession
                val remote = session?.remoteMediaClient
                val media = remote?.mediaInfo
                result.success(mapOf(
                    "connected" to (session?.isConnected == true),
                    "connecting" to (session?.isConnecting == true),
                    "name" to session?.castDevice?.friendlyName,
                    "title" to media?.metadata?.getString(MediaMetadata.KEY_TITLE),
                    "playing" to (remote?.isPlaying == true),
                    "buffering" to (remote?.isBuffering == true),
                    "position" to (remote?.approximateStreamPosition ?: 0L),
                    "duration" to (remote?.streamDuration ?: 0L),
                    "idleReason" to (remote?.mediaStatus?.idleReason ?: 0)
                ))
            }
            "castLoad" -> {
                val url = call.argument<String>("url") ?: throw IllegalArgumentException("Falta URL")
                val uri = android.net.Uri.parse(url)
                require(uri.scheme == "http" || uri.scheme == "https") { "Usa un enlace HTTP o HTTPS directo al video" }
                val metadata = MediaMetadata(MediaMetadata.MEDIA_TYPE_MOVIE)
                metadata.putString(MediaMetadata.KEY_TITLE, call.argument<String>("title") ?: "ScreenLink")
                val media = MediaInfo.Builder(url)
                    .setContentType(call.argument<String>("mime") ?: "video/mp4")
                    .setStreamType(MediaInfo.STREAM_TYPE_BUFFERED)
                    .setMetadata(metadata).build()
                client().load(MediaLoadRequestData.Builder().setMediaInfo(media).setAutoplay(true).build())
                    .setResultCallback { response ->
                        if (response.status.isSuccess) result.success(null)
                        else result.error("CAST_LOAD", "La TV rechazó el contenido (código ${response.status.statusCode}). Revisa formato, enlace y acceso de red.", null)
                    }
            }
            "castPlayPause" -> {
                val remote = client()
                val pending = if (remote.isPlaying) remote.pause() else remote.play()
                pending.setResultCallback { response ->
                    if (response.status.isSuccess) result.success(null)
                    else result.error("CAST_CONTROL", "La TV no aceptó el control (${response.status.statusCode})", null)
                }
            }
            "castSeek" -> {
                val remote = client()
                val delta = call.argument<Number>("seconds")?.toLong() ?: 0L
                val duration = remote.streamDuration
                val target = (remote.approximateStreamPosition + delta * 1000).coerceAtLeast(0L)
                val position = if (duration > 0) target.coerceAtMost(duration) else target
                remote.seek(com.google.android.gms.cast.MediaSeekOptions.Builder().setPosition(position).build()).setResultCallback { response ->
                    if (response.status.isSuccess) result.success(null)
                    else result.error("CAST_SEEK", "No se pudo cambiar la posición (${response.status.statusCode})", null)
                }
            }
            "castStop" -> {
                client().stop().setResultCallback { response ->
                    if (response.status.isSuccess) result.success(null)
                    else result.error("CAST_STOP", "No se pudo detener el video", null)
                }
            }
            "castDisconnect" -> { context().sessionManager.endCurrentSession(true); result.success(null) }
            else -> return false
        }
        return true
    }
}
