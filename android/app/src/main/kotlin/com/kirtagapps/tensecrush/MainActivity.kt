package com.kirtagapps.tensecrush

import android.content.Intent
import android.media.*
import android.hardware.*
import io.flutter.plugin.common.EventChannel
import android.graphics.*
import androidx.core.content.FileProvider
import java.io.File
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
        halt()
        updates?.pause()
        super.onPause()
    }

    private val sensors by lazy {getSystemService(SENSOR_SERVICE) as SensorManager}
    private var listener: SensorEventListener? = null
    private fun halt() { listener?.let { sensors.unregisterListener(it) }; listener=null }
    private val sounds = mutableListOf<AudioTrack>()
    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        updates = PlayUpdates(this, engine.dartExecutor.binaryMessenger)
        EventChannel(engine.dartExecutor.binaryMessenger,"rush/gravity").setStreamHandler(object: EventChannel.StreamHandler{
            override fun onListen(args:Any?, sink:EventChannel.EventSink){
                halt()
                val sensor=sensors.getDefaultSensor(Sensor.TYPE_GRAVITY) ?: sensors.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
                if(sensor==null){sink.endOfStream();return}
                val feed=object:SensorEventListener{
                    var lastSample=0L
                    override fun onAccuracyChanged(s:Sensor?,accuracy:Int){}
                    override fun onSensorChanged(e:SensorEvent){
                        if(lastSample>0L && e.timestamp-lastSample<15000000L)return
                        val delta=if(lastSample==0L)0.02 else (e.timestamp-lastSample)*1e-9
                        lastSample=e.timestamp
                        val x=e.values[0].toDouble()
                        val y=e.values[1].toDouble()
                        val axes=when(windowManager.defaultDisplay.rotation){
                            1->listOf(y,x)
                            2->listOf(x,-y)
                            3->listOf(-y,-x)
                            else->listOf(-x,y)
                        }
                        sink.success(axes+delta)
                    }
                }
                listener=feed
                if(!sensors.registerListener(feed,sensor,20000))sink.endOfStream()
            }
            override fun onCancel(args:Any?){halt()}
        })
        for ((id,hz) in listOf(170,660,880,1320,240,1040,110,165,220,147,196,294,95).withIndex()) {
            try {
            val pcm = ShortArray(if (id>=6) 8400 else if (id>=2) 4900 else 2000) { i ->
                val t = i / 24000.0
                val wave = if(id==12){
                    (sin(2*PI*(hz+15*sin(40*t))*t)+.17*sin(920*t))*exp(-14*t)
                } else if (id>=6) {
                    val n=2*PI*hz*t
                    (sin(n)+0.42*sin(2*n)+0.25*sin(3*n))*exp(-8*t) + sin(2*PI*(112-90*t)*t)*exp(-30*t)
                } else (sin(2*PI*hz*t*(1+t))+0.35*sin(PI*hz*3*t))*exp(-19*t)
                (8500*wave).toInt().toShort()
            }
            val track = AudioTrack.Builder()
                .setAudioAttributes(AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_GAME).build())
                .setAudioFormat(AudioFormat.Builder().setSampleRate(24000).setChannelMask(AudioFormat.CHANNEL_OUT_MONO).setEncoding(AudioFormat.ENCODING_PCM_16BIT).build())
                .setTransferMode(AudioTrack.MODE_STATIC).setBufferSizeInBytes(pcm.size*2).build()
            track.write(pcm,0,pcm.size)
            sounds.add(track)
            } catch (_: Exception) { break }
        }
        MethodChannel(engine.dartExecutor.binaryMessenger,"rush/audio").setMethodCallHandler { call, result ->
            when(call.method) {
                "roll" -> {
                    val amount=((call.arguments as List<*>)[0] as Int)/650f
                    runCatching { sounds.getOrNull(12)?.apply {stop();reloadStaticData();setVolume(amount);play()} }
                }
                "tone", "beat" -> {
                    val a=call.arguments as List<*>
                    val index=a[0] as Int
                    val id=if(call.method=="tone") index else {
                        val steps=if(a[2]==1) listOf(2,5,1,4,3,1,5,2) else listOf(0,1,0,3,0,2,4,1)
                        6+steps[index]
                    }
                    runCatching {
                        sounds.getOrNull(id)?.apply {
                            stop()
                            reloadStaticData()
                            setVolume((a[1] as Int)/100f)
                            play()
                        }
                    }
                }
                "card" -> {
                    val data=call.arguments as List<*>
                    val message="${data[2]} • ${data[3]} https://play.google.com/store/apps/details?id=$packageName"
                    Thread {
                        val uri=runCatching {
                            val image=Bitmap.createBitmap(1080,1080,Bitmap.Config.ARGB_8888)
                            val canvas=Canvas(image)
                            canvas.drawColor(Color.rgb(9,13,33))
                            val p=Paint(Paint.ANTI_ALIAS_FLAG)
                            p.color=Color.rgb(80,255,213)
                            p.textAlign=Paint.Align.CENTER
                            p.typeface=Typeface.DEFAULT_BOLD
                            p.style=Paint.Style.STROKE
                            p.strokeWidth=10f
                            canvas.drawRoundRect(48f,48f,1032f,1032f,92f,92f,p)
                            p.style=Paint.Style.FILL
                            p.textSize=62f
                            canvas.drawText("10 SEC RUSH",540f,190f,p)
                            canvas.drawText(data[0].toString(),540f,340f,p)
                            p.color=Color.WHITE
                            p.textSize=240f
                            canvas.drawText(data[1].toString(),540f,640f,p)
                            p.textSize=52f
                            canvas.drawText(data[3].toString(),540f,840f,p)
                            val dir=File(cacheDir,"cards").apply { mkdirs() }
                            val out=File(dir,"score.png")
                            out.outputStream().use { image.compress(Bitmap.CompressFormat.PNG,100,it) }
                            image.recycle()
                            FileProvider.getUriForFile(this,"$packageName.cards",out)
                        }.getOrNull()
                        runOnUiThread {
                            if(!isFinishing && !isDestroyed) runCatching {
                                startActivity(Intent.createChooser(Intent(Intent.ACTION_SEND).apply {
                                    type=if(uri==null) "text/plain" else "image/png"
                                    putExtra(Intent.EXTRA_TEXT,message)
                                    if(uri!=null) {
                                        putExtra(Intent.EXTRA_STREAM,uri)
                                        addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                                    }
                                },null))
                            }
                        }
                    }.start()
                }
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
        halt()
        updates?.destroy()
        sounds.forEach { it.release() }
        super.onDestroy()
    }
}
