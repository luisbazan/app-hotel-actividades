package com.viravira.staff_app

import android.content.Intent
import android.net.Uri
import android.provider.Settings
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private val recognizer by lazy {
        TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)
    }

    /** OCR del pasaporte (zona MRZ) con ML Kit, on-device. */
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "viravira/ocr")
            .setMethodCallHandler { call, result ->
                if (call.method == "openSettings") {
                    startActivity(
                        Intent(
                            Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                            Uri.fromParts("package", packageName, null),
                        ),
                    )
                    result.success(null)
                    return@setMethodCallHandler
                }
                val path = call.arguments as? String
                if (call.method != "recognize" || path == null) {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val image = try {
                    InputImage.fromFilePath(this, Uri.fromFile(File(path)))
                } catch (e: Exception) {
                    result.error("bad_image", e.message, null)
                    return@setMethodCallHandler
                }
                recognizer.process(image)
                    .addOnSuccessListener { result.success(it.text) }
                    .addOnFailureListener { result.error("ocr_failed", it.message, null) }
            }
    }
}
