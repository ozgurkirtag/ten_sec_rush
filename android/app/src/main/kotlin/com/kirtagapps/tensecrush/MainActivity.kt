package com.kirtagapps.tensecrush

import android.content.Intent
import android.media.*
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import kotlin.math.*

class MainActivity : FlutterActivity() {
    private var updates: PlayUpdates? = null
    override fun onResume() {
        super.onResume()
        updates?.resume()
    }
    override fun onPause() {
        updates?.pause()
        super.onPause()
    }

    private val sounds = mutableListOf<AudioTrack>()
    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        updates = PlayUpdates(this, engine.dartExecutor.binaryMessenger)
        for (hz in listOf(170,660,880)) {
            val pcm = ShortArray(if (hz==880) 4800 else 2000) { i ->
                val t = i / 24000.0
                (8500 * exp(-19*t) * sin(2*PI*hz*t*(1+t))).toInt().toShort()
            }
            val track = AudioTrack.Builder()
                .setAudioAttributes(AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_GAME).build())
                .setAudioFormat(AudioFormat.Builder().setSampleRate(24000).setChannelMask(AudioFormat.CHANNEL_OUT_MONO).setEncoding(AudioFormat.ENCODING_PCM_16BIT).build())
                .setTransferMode(AudioTrack.MODE_STATIC).setBufferSizeInBytes(pcm.size*2).build()
            track.write(pcm,0,pcm.size)
            sounds.add(track)
        }
        MethodChannel(engine.dartExecutor.binaryMessenger,"rush/audio").setMethodCallHandler { call, result ->
            when(call.method) {
                "tone" -> sounds[call.arguments as Int].apply { stop(); reloadStaticData(); play() }
                "privacy" -> {
                    val page = Intent(Intent.ACTION_VIEW, android.net.Uri.parse("https://ozgurkirtag.github.io/10-sec-rush/"))
                    try { startActivity(page) } catch (_: android.content.ActivityNotFoundException) {
                        android.widget.Toast.makeText(this, page.dataString, android.widget.Toast.LENGTH_LONG).show()
                    }
                }
                "share" -> startActivity(Intent.createChooser(Intent(Intent.ACTION_SEND).apply {
                    type="text/plain"
                    putExtra(Intent.EXTRA_TEXT,call.arguments as String)
                },null))
                else -> return@setMethodCallHandler result.notImplemented()
            }
            result.success(null)
        }
    }
    override fun onDestroy() {
        updates?.destroy()
        sounds.forEach { it.release() }
        super.onDestroy()
    }
}
