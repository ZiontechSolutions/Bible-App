package com.bibleapp.bible_app

import android.app.Activity
import android.content.Intent
import android.graphics.Paint
import android.graphics.pdf.PdfDocument
import android.os.Bundle
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import android.text.Layout
import android.text.StaticLayout
import android.text.TextPaint
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.util.Locale

class MainActivity : FlutterActivity() {
    private var speech: TextToSpeech? = null
    private var speechReady = false
    private var speechChannel: MethodChannel? = null
    private var pendingDocument: MethodChannel.Result? = null
    private var pendingText: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        MethodChannel(messenger, "bible_app/reader_controls").setMethodCallHandler { call, result ->
            if (call.method == "setKeepScreenOn") {
                if (call.argument<Boolean>("enabled") == true)
                    window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                else window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                result.success(null)
            } else result.notImplemented()
        }
        speechChannel = MethodChannel(messenger, "bible_app/speech")
        speechChannel!!.setMethodCallHandler { call, result ->
            when (call.method) {
                "speak" -> {
                    val engine = speech
                    if (!speechReady || engine == null) {
                        result.error("not_ready", "Text to speech is not ready. Check device speech settings.", null)
                    } else {
                        val locale = if (call.argument<String>("language") == "sw")
                            Locale("sw", "KE") else Locale.US
                        val availability = engine.setLanguage(locale)
                        if (availability < TextToSpeech.LANG_AVAILABLE) {
                            result.error("language", "Install a speech voice for " + locale.displayLanguage, null)
                        } else {
                            engine.setSpeechRate((call.argument<Double>("rate") ?: 1.0).toFloat())
                            val status = engine.speak(call.argument<String>("text") ?: "",
                                TextToSpeech.QUEUE_FLUSH, Bundle(), call.argument<String>("id") ?: "")
                            if (status == TextToSpeech.ERROR) result.error("speech", "Speech failed", null)
                            else result.success(null)
                        }
                    }
                }
                "stop" -> { speech?.stop(); result.success(null) }
                else -> result.notImplemented()
            }
        }
        speech = TextToSpeech(this) { status ->
            speechReady = status == TextToSpeech.SUCCESS
            if (speechReady) speech?.setOnUtteranceProgressListener(object : UtteranceProgressListener() {
                override fun onStart(id: String?) {}
                override fun onDone(id: String?) {
                    runOnUiThread { speechChannel?.invokeMethod("done", id) }
                }
                @Deprecated("Deprecated in Java")
                override fun onError(id: String?) {
                    runOnUiThread { speechChannel?.invokeMethod("error", id) }
                }
            })
        }
        MethodChannel(messenger, "bible_app/documents").setMethodCallHandler { call, result ->
            when (call.method) {
                "save", "open" -> {
                    if (pendingDocument != null) {
                        result.error("busy", "A document picker is already open", null)
                    } else {
                        val saving = call.method == "save"
                        val intent = if (saving) Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = "application/json"
                            putExtra(Intent.EXTRA_TITLE, "bible-study-backup.json")
                        } else Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = "*/*"
                        }
                        pendingDocument = result
                        pendingText = if (saving) call.argument<String>("text") else null
                        try { startActivityForResult(intent, 8172) }
                        catch (e: Exception) {
                            pendingDocument = null; pendingText = null
                            result.error("picker", e.message, null)
                        }
                    }
                }
                "pdf" -> {
                    try { result.success(makePdf(call.argument<String>("text") ?: "")) }
                    catch (e: Exception) { result.error("pdf", e.message, null) }
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != 8172) return
        val result = pendingDocument ?: return
        val text = pendingText
        pendingDocument = null
        pendingText = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) { result.success(null); return }
        try {
            if (text != null) {
                contentResolver.openOutputStream(uri)?.use { it.write(text.toByteArray(Charsets.UTF_8)) }
                    ?: throw IllegalStateException("Cannot open output file")
                result.success(true)
            } else {
                val bytes = contentResolver.openInputStream(uri)?.use { input ->
                    val out = ByteArrayOutputStream()
                    val buffer = ByteArray(8192)
                    while (true) {
                        val count = input.read(buffer)
                        if (count < 0) break
                        out.write(buffer, 0, count)
                        if (out.size() > 32 * 1024 * 1024) throw IllegalArgumentException("Backup exceeds 32 MB")
                    }
                    out.toByteArray()
                } ?: throw IllegalStateException("Cannot open input file")
                result.success(bytes.toString(Charsets.UTF_8))
            }
        } catch (e: Exception) { result.error("document", e.message, null) }
    }

    private fun makePdf(text: String): ByteArray {
        val pdf = PdfDocument()
        val paint = TextPaint(Paint.ANTI_ALIAS_FLAG).apply { textSize = 13f; color = android.graphics.Color.BLACK }
        val layout = StaticLayout.Builder.obtain(text, 0, text.length, paint, 500)
            .setAlignment(Layout.Alignment.ALIGN_NORMAL).setIncludePad(true).build()
        var top = 0
        var pageNumber = 1
        var line = 0
        while (top < layout.height) {
            var endLine = line
            while (endLine + 1 < layout.lineCount && layout.getLineBottom(endLine + 1) - top <= 720) {
                endLine++
            }
            val bottom = layout.getLineBottom(endLine)
            val page = pdf.startPage(PdfDocument.PageInfo.Builder(572, 792, pageNumber++).create())
            val canvas = page.canvas
            canvas.save()
            canvas.clipRect(36f, 36f, 536f, 36f + bottom - top)
            canvas.translate(36f, 36f - top)
            layout.draw(canvas)
            canvas.restore()
            pdf.finishPage(page)
            top = bottom
            line = endLine + 1
            if (line >= layout.lineCount) break
        }
        val out = ByteArrayOutputStream()
        pdf.writeTo(out)
        pdf.close()
        return out.toByteArray()
    }

    override fun onDestroy() {
        speech?.stop()
        speech?.shutdown()
        speech = null
        super.onDestroy()
    }
}

