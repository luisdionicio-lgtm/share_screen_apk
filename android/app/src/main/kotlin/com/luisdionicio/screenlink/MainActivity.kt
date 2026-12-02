package com.luisdionicio.screenlink

import android.app.UiModeManager
import android.content.Context
import android.content.Intent
import android.content.res.Configuration
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.net.nsd.NsdManager
import android.net.nsd.NsdServiceInfo
import android.net.wifi.WifiManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private lateinit var nsd: NsdManager
    private var sink: EventChannel.EventSink? = null
    private var discovery: NsdManager.DiscoveryListener? = null
    private var registration: NsdManager.RegistrationListener? = null
    private var multicast: WifiManager.MulticastLock? = null
    private val handler = Handler(Looper.getMainLooper())
    private val resolving = java.util.ArrayDeque<NsdServiceInfo>()
    private var busy = false
    private var audioPermissionResult: MethodChannel.Result? = null
    private var serviceName: String? = null
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        nsd = getSystemService(Context.NSD_SERVICE) as NsdManager
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, "screenlink/discovery").setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink) { sink = events }
            override fun onCancel(arguments: Any?) { sink = null; stopDiscovery() }
        })
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "screenlink/platform").setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "info" -> {
                        val cm = getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
                        val wifi = cm.allNetworks.any { cm.getNetworkCapabilities(it)?.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) == true }
                        val localNetwork = cm.allNetworks.firstOrNull {
                            val caps = cm.getNetworkCapabilities(it)
                            caps?.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) == true || caps?.hasTransport(NetworkCapabilities.TRANSPORT_ETHERNET) == true
                        }
                        val ip = localNetwork?.let { cm.getLinkProperties(it)?.linkAddresses?.firstOrNull { a -> a.address is java.net.Inet4Address }?.address?.hostAddress }
                        val tv = (getSystemService(Context.UI_MODE_SERVICE) as UiModeManager).currentModeType == Configuration.UI_MODE_TYPE_TELEVISION
                        result.success(mapOf("name" to Build.MODEL, "sdk" to Build.VERSION.SDK_INT, "wifi" to wifi, "tv" to tv, "ip" to ip))
                    }
                    "discover" -> { discover(); result.success(null) }
                    "stopDiscovery" -> { stopDiscovery(); result.success(null) }
                    "advertise" -> { advertise(call.argument<Int>("port")!!); result.success(null) }
                    "unadvertise" -> { unadvertise(); result.success(null) }
                    "captureActive" -> result.success(com.cloudwebrtc.webrtc.PlaybackCapture.projection != null)
                    "requestAudioPermission" -> {
                        if (Build.VERSION.SDK_INT < 23 || checkSelfPermission(android.Manifest.permission.RECORD_AUDIO) == android.content.pm.PackageManager.PERMISSION_GRANTED) result.success(true)
                        else { audioPermissionResult = result; requestPermissions(arrayOf(android.Manifest.permission.RECORD_AUDIO), 2402) }
                    }
                    "startCaptureService" -> {
                        val intent = Intent(this, CaptureService::class.java).putExtra("microphone", call.argument<Boolean>("microphone") == true)
                        if (Build.VERSION.SDK_INT >= 26) startForegroundService(intent) else startService(intent)
                        handler.postDelayed({ result.success(null) }, 350)
                    }
                    "stopCaptureService" -> { stopService(Intent(this, CaptureService::class.java)); result.success(null) }
                    else -> result.notImplemented()
                }
            } catch (e: Exception) { result.error("PLATFORM", e.message, null) }
        }
    }
    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == 2402) { audioPermissionResult?.success(grantResults.isNotEmpty() && grantResults[0] == android.content.pm.PackageManager.PERMISSION_GRANTED); audioPermissionResult = null }
    }
    private fun discover() {
        stopDiscovery()
        val wifi = applicationContext.getSystemService(Context.WIFI_SERVICE) as WifiManager
        multicast = wifi.createMulticastLock("screenlink-discovery").apply { setReferenceCounted(false); acquire() }
        discovery = object : NsdManager.DiscoveryListener {
            override fun onDiscoveryStarted(type: String) {}
            override fun onDiscoveryStopped(type: String) {}
            override fun onStartDiscoveryFailed(type: String, code: Int) { handler.post { sink?.error("DISCOVERY", "No se pudo iniciar DNS-SD: $code", null) }; stopDiscovery() }
            override fun onStopDiscoveryFailed(type: String, code: Int) {}
            override fun onServiceLost(info: NsdServiceInfo) {}
            override fun onServiceFound(info: NsdServiceInfo) {
                if (info.serviceName == serviceName) return
                handler.post { resolving.add(info); resolveNext() }
            }
        }
        nsd.discoverServices("_screenlink._tcp.", NsdManager.PROTOCOL_DNS_SD, discovery)
    }
    @Suppress("DEPRECATION")
    private fun resolveNext() {
        if (busy || resolving.isEmpty()) return
        busy = true
        val info = resolving.removeFirst()
        nsd.resolveService(info, object : NsdManager.ResolveListener {
            override fun onResolveFailed(service: NsdServiceInfo, code: Int) { handler.post { busy = false; resolveNext() } }
            override fun onServiceResolved(service: NsdServiceInfo) {
                val host = service.host?.hostAddress
                handler.post {
                    if (discovery != null && host != null && !host.contains(":")) sink?.success(mapOf("name" to service.serviceName, "host" to host, "port" to service.port))
                    busy = false; resolveNext()
                }
            }
        })
    }
    private fun stopDiscovery() {
        discovery?.let { try { nsd.stopServiceDiscovery(it) } catch (_: Exception) {} }
        discovery = null; resolving.clear()
        multicast?.let { if (it.isHeld) it.release() }; multicast = null
    }
    private fun advertise(port: Int) {
        unadvertise()
        window.addFlags(android.view.WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        val info = NsdServiceInfo().apply {
            serviceName = "ScreenLink ${Build.MODEL}"
            serviceType = "_screenlink._tcp."
            setPort(port)
            setAttribute("version", "1")
        }
        registration = object : NsdManager.RegistrationListener {
            override fun onServiceRegistered(info: NsdServiceInfo) { serviceName = info.serviceName }
            override fun onRegistrationFailed(info: NsdServiceInfo, code: Int) { handler.post { sink?.error("ADVERTISE", "Error de anuncio DNS-SD: $code", null) } }
            override fun onServiceUnregistered(info: NsdServiceInfo) {}
            override fun onUnregistrationFailed(info: NsdServiceInfo, code: Int) {}
        }
        nsd.registerService(info, NsdManager.PROTOCOL_DNS_SD, registration)
    }
    private fun unadvertise() {
        window.clearFlags(android.view.WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        registration?.let { try { nsd.unregisterService(it) } catch (_: Exception) {} }
        registration = null; serviceName = null
    }
    override fun onDestroy() { stopDiscovery(); unadvertise(); super.onDestroy() }
}
