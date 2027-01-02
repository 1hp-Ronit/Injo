package com.injo.app

import android.app.Activity
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Matrix
import android.media.ExifInterface
import android.net.Uri
import android.provider.MediaStore
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream
import java.io.InputStream
import java.util.UUID
import kotlin.math.max
import kotlin.math.roundToInt

class MainActivity : FlutterActivity() {
    companion object {
        private const val FILE_PICKER_CHANNEL = "com.injo.app/file_picker"
        private const val MEDIA_PICKER_CHANNEL = "com.injo.app/media_picker"
        private const val REQ_PICK_MARKDOWN = 4102
        private const val REQ_PICK_IMAGE = 4103
        private const val REQ_CAPTURE_IMAGE = 4104
        private const val MAX_IMAGE_DIMENSION = 1600
        private const val JPEG_QUALITY = 85
    }

    private var pendingMarkdownResult: MethodChannel.Result? = null
    private var pendingMediaResult: MethodChannel.Result? = null
    private var pendingCameraFile: File? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger

        MethodChannel(messenger, FILE_PICKER_CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "pickMarkdownFile") {
                    if (pendingMarkdownResult != null) {
                        result.error("BUSY", "A file picker is already open.", null)
                        return@setMethodCallHandler
                    }
                    pendingMarkdownResult = result
                    val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                        addCategory(Intent.CATEGORY_OPENABLE)
                        type = "*/*"
                        putExtra(
                            Intent.EXTRA_MIME_TYPES,
                            arrayOf(
                                "text/markdown",
                                "text/x-markdown",
                                "text/plain",
                                "application/octet-stream",
                            ),
                        )
                    }
                    @Suppress("DEPRECATION")
                    startActivityForResult(intent, REQ_PICK_MARKDOWN)
                } else {
                    result.notImplemented()
                }
            }

        MethodChannel(messenger, MEDIA_PICKER_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "pickImageFromGallery" -> launchGalleryPicker(result)
                    "captureImageFromCamera" -> launchCameraCapture(result)
                    else -> result.notImplemented()
                }
            }
    }

    private fun launchGalleryPicker(result: MethodChannel.Result) {
        if (pendingMediaResult != null) {
            result.error("BUSY", "A media picker is already open.", null)
            return
        }
        pendingMediaResult = result
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "image/*"
        }
        @Suppress("DEPRECATION")
        startActivityForResult(intent, REQ_PICK_IMAGE)
    }

    private fun launchCameraCapture(result: MethodChannel.Result) {
        if (pendingMediaResult != null) {
            result.error("BUSY", "A media picker is already open.", null)
            return
        }
        val captureIntent = Intent(MediaStore.ACTION_IMAGE_CAPTURE)
        if (captureIntent.resolveActivity(packageManager) == null) {
            result.error("NO_CAMERA", "No camera app is available on this device.", null)
            return
        }
        try {
            val captureDir = File(cacheDir, "camera_captures").apply { mkdirs() }
            val tempFile = File(captureDir, "${UUID.randomUUID()}.jpg")
            val photoUri = FileProvider.getUriForFile(
                this,
                "$packageName.fileprovider",
                tempFile,
            )
            captureIntent.putExtra(MediaStore.EXTRA_OUTPUT, photoUri)
            captureIntent.addFlags(
                Intent.FLAG_GRANT_WRITE_URI_PERMISSION or Intent.FLAG_GRANT_READ_URI_PERMISSION,
            )
            pendingCameraFile = tempFile
            pendingMediaResult = result
            @Suppress("DEPRECATION")
            startActivityForResult(captureIntent, REQ_CAPTURE_IMAGE)
        } catch (e: Exception) {
            pendingCameraFile?.delete()
            pendingCameraFile = null
            pendingMediaResult = null
            result.error("CAMERA_ERROR", e.localizedMessage ?: "Could not open camera.", null)
        }
    }

    @Suppress("DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        when (requestCode) {
            REQ_PICK_MARKDOWN -> handleMarkdownResult(resultCode, data)
            REQ_PICK_IMAGE -> handleGalleryImageResult(resultCode, data)
            REQ_CAPTURE_IMAGE -> handleCameraImageResult(resultCode)
        }
    }

    private fun handleMarkdownResult(resultCode: Int, data: Intent?) {
        val callback = pendingMarkdownResult ?: return
        pendingMarkdownResult = null

        if (resultCode != Activity.RESULT_OK || data?.data == null) {
            callback.success(null)
            return
        }

        try {
            val uri = data.data!!
            val content = contentResolver.openInputStream(uri)
                ?.bufferedReader(Charsets.UTF_8)
                ?.use { it.readText() }
            callback.success(content)
        } catch (e: Exception) {
            callback.error("READ_ERROR", e.localizedMessage ?: "Could not read file.", null)
        }
    }

    private fun handleGalleryImageResult(resultCode: Int, data: Intent?) {
        val callback = pendingMediaResult ?: return
        pendingMediaResult = null

        val uri: Uri? = if (resultCode == Activity.RESULT_OK) data?.data else null
        if (uri == null) {
            callback.success(null)
            return
        }

        // Open the input stream synchronously while the temporary URI grant is active.
        val inputStream: InputStream? = try {
            contentResolver.openInputStream(uri)
        } catch (e: Exception) {
            callback.error(
                "IMAGE_ERROR",
                e.localizedMessage ?: "Could not open selected image.",
                null,
            )
            return
        }
        if (inputStream == null) {
            callback.error("IMAGE_ERROR", "Could not open selected image.", null)
            return
        }

        Thread {
            val cacheDirForImports = File(cacheDir, "media_imports").apply { mkdirs() }
            val tempFile = File(cacheDirForImports, "${UUID.randomUUID()}.tmp")
            try {
                inputStream.use { input ->
                    FileOutputStream(tempFile).use { output ->
                        input.copyTo(output)
                    }
                }
                val savedPath = saveCompressedImageFromFile(tempFile)
                runOnUiThread { callback.success(savedPath) }
            } catch (e: Exception) {
                runOnUiThread {
                    callback.error(
                        "IMAGE_ERROR",
                        e.localizedMessage ?: "Could not process selected image.",
                        null,
                    )
                }
            } finally {
                tempFile.delete()
            }
        }.start()
    }

    private fun handleCameraImageResult(resultCode: Int) {
        val callback = pendingMediaResult ?: return
        val tempFile = pendingCameraFile
        pendingMediaResult = null
        pendingCameraFile = null

        if (resultCode != Activity.RESULT_OK || tempFile == null || !tempFile.exists()) {
            tempFile?.delete()
            callback.success(null)
            return
        }

        Thread {
            try {
                val savedPath = saveCompressedImageFromFile(tempFile)
                runOnUiThread { callback.success(savedPath) }
            } catch (e: Exception) {
                runOnUiThread {
                    callback.error(
                        "IMAGE_ERROR",
                        e.localizedMessage ?: "Could not process captured image.",
                        null,
                    )
                }
            } finally {
                tempFile.delete()
            }
        }.start()
    }

    private fun saveCompressedImageFromFile(sourceFile: File): String {
        val path = sourceFile.absolutePath
        // Note: decodeFile returns null when inJustDecodeBounds is true; inspect outWidth/outHeight instead.
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(path, bounds)
        if (bounds.outWidth <= 0 || bounds.outHeight <= 0) {
            throw IllegalStateException("Selected file is not a valid image.")
        }

        val sampleSize = computeInSampleSize(
            srcWidth = bounds.outWidth,
            srcHeight = bounds.outHeight,
            maxDimension = MAX_IMAGE_DIMENSION,
        )

        val decodeOptions = BitmapFactory.Options().apply { inSampleSize = sampleSize }
        val decoded = BitmapFactory.decodeFile(path, decodeOptions)
            ?: throw IllegalStateException("Could not decode image.")

        var rotated: Bitmap = decoded
        try {
            val orientation = ExifInterface(path).getAttributeInt(
                ExifInterface.TAG_ORIENTATION,
                ExifInterface.ORIENTATION_NORMAL,
            )
            val matrix = exifMatrix(orientation)
            if (matrix != null) {
                rotated = Bitmap.createBitmap(
                    decoded,
                    0,
                    0,
                    decoded.width,
                    decoded.height,
                    matrix,
                    true,
                )
                if (rotated !== decoded) {
                    decoded.recycle()
                }
            }
        } catch (_: Exception) {
            // Keep decoded bitmap if EXIF metadata is unavailable.
        }

        var outputBitmap: Bitmap = rotated
        val maxEdge = max(rotated.width, rotated.height)
        if (maxEdge > MAX_IMAGE_DIMENSION) {
            val scale = MAX_IMAGE_DIMENSION.toFloat() / maxEdge.toFloat()
            val targetWidth = max(1, (rotated.width * scale).roundToInt())
            val targetHeight = max(1, (rotated.height * scale).roundToInt())
            outputBitmap = Bitmap.createScaledBitmap(rotated, targetWidth, targetHeight, true)
            if (outputBitmap !== rotated) {
                rotated.recycle()
            }
        }

        val imagesDir = File(filesDir, "checkin_images").apply { mkdirs() }
        val targetFile = File(imagesDir, "${UUID.randomUUID()}.jpg")
        try {
            FileOutputStream(targetFile).use { out ->
                outputBitmap.compress(Bitmap.CompressFormat.JPEG, JPEG_QUALITY, out)
            }
        } finally {
            outputBitmap.recycle()
        }
        return targetFile.absolutePath
    }

    private fun computeInSampleSize(srcWidth: Int, srcHeight: Int, maxDimension: Int): Int {
        var inSampleSize = 1
        if (srcWidth > maxDimension || srcHeight > maxDimension) {
            val halfWidth = srcWidth / 2
            val halfHeight = srcHeight / 2
            while (
                (halfWidth / inSampleSize) >= maxDimension ||
                (halfHeight / inSampleSize) >= maxDimension
            ) {
                inSampleSize *= 2
            }
        }
        return inSampleSize
    }

    private fun exifMatrix(orientation: Int): Matrix? {
        val matrix = Matrix()
        when (orientation) {
            ExifInterface.ORIENTATION_FLIP_HORIZONTAL -> matrix.setScale(-1f, 1f)
            ExifInterface.ORIENTATION_ROTATE_180 -> matrix.setRotate(180f)
            ExifInterface.ORIENTATION_FLIP_VERTICAL -> {
                matrix.setRotate(180f)
                matrix.postScale(-1f, 1f)
            }
            ExifInterface.ORIENTATION_TRANSPOSE -> {
                matrix.setRotate(90f)
                matrix.postScale(-1f, 1f)
            }
            ExifInterface.ORIENTATION_ROTATE_90 -> matrix.setRotate(90f)
            ExifInterface.ORIENTATION_TRANSVERSE -> {
                matrix.setRotate(-90f)
                matrix.postScale(-1f, 1f)
            }
            ExifInterface.ORIENTATION_ROTATE_270 -> matrix.setRotate(-90f)
            else -> return null
        }
        return matrix
    }
}
