package com.injo.app

import android.app.Activity
import android.app.KeyguardManager
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Matrix
import android.hardware.biometrics.BiometricManager
import android.hardware.biometrics.BiometricPrompt
import android.media.ExifInterface
import android.net.Uri
import android.os.Build
import android.os.CancellationSignal
import android.provider.MediaStore
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.FileOutputStream
import java.io.InputStream
import java.util.UUID
import java.util.zip.ZipEntry
import java.util.zip.ZipInputStream
import java.util.zip.ZipOutputStream
import kotlin.math.max
import kotlin.math.roundToInt

class MainActivity : FlutterActivity() {
    companion object {
        private const val FILE_PICKER_CHANNEL = "com.injo.app/file_picker"
        private const val MEDIA_PICKER_CHANNEL = "com.injo.app/media_picker"
        private const val BACKUP_CHANNEL = "com.injo.app/backup"
        private const val AUTH_CHANNEL = "com.injo.app/auth"
        private const val REQ_PICK_MARKDOWN = 4102
        private const val REQ_PICK_IMAGE = 4103
        private const val REQ_CAPTURE_IMAGE = 4104
        private const val REQ_EXPORT_BACKUP = 4105
        private const val REQ_IMPORT_BACKUP = 4106
        private const val REQ_CONFIRM_CREDENTIAL = 4107
        private const val MAX_IMAGE_DIMENSION = 1080
        private const val MAX_IMAGE_BYTES = 180 * 1024
        private const val INITIAL_WEBP_QUALITY = 72
        private const val MIN_WEBP_QUALITY = 40
    }

    private var pendingMarkdownResult: MethodChannel.Result? = null
    private var pendingMediaResult: MethodChannel.Result? = null
    private var pendingCameraFile: File? = null
    private var pendingBackupResult: MethodChannel.Result? = null
    private var pendingBackupJson: String? = null
    private var pendingBackupImages: List<String> = emptyList()
    private var pendingAuthResult: MethodChannel.Result? = null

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

        MethodChannel(messenger, BACKUP_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "exportBackupZip" -> {
                        val fileName = call.argument<String>("fileName") ?: "injo-backup.zip"
                        val json = call.argument<String>("json") ?: ""
                        @Suppress("UNCHECKED_CAST")
                        val images = call.argument<List<String>>("imagePaths") ?: emptyList()
                        launchBackupExport(fileName, json, images, result)
                    }
                    "importBackupZip" -> launchBackupImport(result)
                    else -> result.notImplemented()
                }
            }

        MethodChannel(messenger, AUTH_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "canAuthenticate" -> result.success(canAuthenticateDevice())
                    "authenticate" -> {
                        val reason = call.argument<String>("reason") ?: "Unlock Injo"
                        authenticateDevice(reason, result)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun canAuthenticateDevice(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            val bm = getSystemService(BiometricManager::class.java)
            bm != null && bm.canAuthenticate(
                BiometricManager.Authenticators.BIOMETRIC_WEAK or
                    BiometricManager.Authenticators.DEVICE_CREDENTIAL,
            ) == BiometricManager.BIOMETRIC_SUCCESS
        } else {
            val km = getSystemService(Context.KEYGUARD_SERVICE) as? KeyguardManager
            km?.isDeviceSecure == true
        }
    }

    private fun authenticateDevice(reason: String, result: MethodChannel.Result) {
        if (pendingAuthResult != null) {
            result.error("BUSY", "Authentication is already in progress.", null)
            return
        }
        if (!canAuthenticateDevice()) {
            result.success(false)
            return
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            pendingAuthResult = result
            val builder = BiometricPrompt.Builder(this)
                .setTitle("Injo")
                .setSubtitle(reason)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                builder.setAllowedAuthenticators(
                    BiometricManager.Authenticators.BIOMETRIC_WEAK or
                        BiometricManager.Authenticators.DEVICE_CREDENTIAL,
                )
            } else {
                @Suppress("DEPRECATION")
                builder.setDeviceCredentialAllowed(true)
            }
            val prompt = builder.build()
            prompt.authenticate(
                CancellationSignal(),
                mainExecutor,
                object : BiometricPrompt.AuthenticationCallback() {
                    override fun onAuthenticationSucceeded(authResult: BiometricPrompt.AuthenticationResult?) {
                        val cb = pendingAuthResult ?: return
                        pendingAuthResult = null
                        cb.success(true)
                    }

                    override fun onAuthenticationError(errorCode: Int, errString: CharSequence?) {
                        val cb = pendingAuthResult ?: return
                        pendingAuthResult = null
                        cb.success(false)
                    }

                    override fun onAuthenticationFailed() {
                        // System prompt remains open and lets the user retry.
                    }
                },
            )
            return
        }

        val km = getSystemService(Context.KEYGUARD_SERVICE) as? KeyguardManager
        @Suppress("DEPRECATION")
        val intent = km?.createConfirmDeviceCredentialIntent("Injo", reason)
        if (intent == null) {
            result.success(false)
            return
        }
        pendingAuthResult = result
        @Suppress("DEPRECATION")
        startActivityForResult(intent, REQ_CONFIRM_CREDENTIAL)
    }

    private fun launchBackupExport(
        fileName: String,
        json: String,
        imagePaths: List<String>,
        result: MethodChannel.Result,
    ) {
        if (pendingBackupResult != null) {
            result.error("BUSY", "A backup dialog is already open.", null)
            return
        }
        pendingBackupResult = result
        pendingBackupJson = json
        pendingBackupImages = imagePaths
        val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "application/zip"
            putExtra(Intent.EXTRA_TITLE, fileName)
        }
        @Suppress("DEPRECATION")
        startActivityForResult(intent, REQ_EXPORT_BACKUP)
    }

    private fun launchBackupImport(result: MethodChannel.Result) {
        if (pendingBackupResult != null) {
            result.error("BUSY", "A backup dialog is already open.", null)
            return
        }
        pendingBackupResult = result
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "*/*"
            putExtra(
                Intent.EXTRA_MIME_TYPES,
                arrayOf(
                    "application/zip",
                    "application/x-zip-compressed",
                    "application/octet-stream",
                ),
            )
        }
        @Suppress("DEPRECATION")
        startActivityForResult(intent, REQ_IMPORT_BACKUP)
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
            REQ_EXPORT_BACKUP -> handleBackupExportResult(resultCode, data)
            REQ_IMPORT_BACKUP -> handleBackupImportResult(resultCode, data)
            REQ_CONFIRM_CREDENTIAL -> {
                val cb = pendingAuthResult ?: return
                pendingAuthResult = null
                cb.success(resultCode == Activity.RESULT_OK)
            }
        }
    }

    private fun handleBackupExportResult(resultCode: Int, data: Intent?) {
        val callback = pendingBackupResult ?: return
        val json = pendingBackupJson ?: ""
        val images = pendingBackupImages
        pendingBackupResult = null
        pendingBackupJson = null
        pendingBackupImages = emptyList()

        val uri: Uri? = if (resultCode == Activity.RESULT_OK) data?.data else null
        if (uri == null) {
            callback.success(false)
            return
        }

        val outputStream = try {
            contentResolver.openOutputStream(uri)
        } catch (e: Exception) {
            callback.error("BACKUP_ERROR", e.localizedMessage ?: "Could not open destination.", null)
            return
        }
        if (outputStream == null) {
            callback.error("BACKUP_ERROR", "Could not open backup destination.", null)
            return
        }

        Thread {
            try {
                ZipOutputStream(outputStream.buffered()).use { zip ->
                    zip.putNextEntry(ZipEntry("injo-backup.json"))
                    zip.write(json.toByteArray(Charsets.UTF_8))
                    zip.closeEntry()

                    val addedNames = mutableSetOf<String>()
                    for (rawPath in images) {
                        val file = File(rawPath)
                        if (!file.exists() || !file.isFile) continue
                        val name = file.name
                        if (!addedNames.add(name)) continue
                        zip.putNextEntry(ZipEntry("images/$name"))
                        file.inputStream().use { input -> input.copyTo(zip) }
                        zip.closeEntry()
                    }
                }
                runOnUiThread { callback.success(true) }
            } catch (e: Exception) {
                runOnUiThread {
                    callback.error(
                        "BACKUP_ERROR",
                        e.localizedMessage ?: "Could not create backup archive.",
                        null,
                    )
                }
            }
        }.start()
    }

    private fun handleBackupImportResult(resultCode: Int, data: Intent?) {
        val callback = pendingBackupResult ?: return
        pendingBackupResult = null

        val uri: Uri? = if (resultCode == Activity.RESULT_OK) data?.data else null
        if (uri == null) {
            callback.success(null)
            return
        }

        val inputStream = try {
            contentResolver.openInputStream(uri)
        } catch (e: Exception) {
            callback.error("RESTORE_ERROR", e.localizedMessage ?: "Could not open backup.", null)
            return
        }
        if (inputStream == null) {
            callback.error("RESTORE_ERROR", "Could not open backup archive.", null)
            return
        }

        Thread {
            try {
                var backupJson: String? = null
                val restoredImages = mutableMapOf<String, String>()
                val imagesDir = File(filesDir, "checkin_images").apply { mkdirs() }
                val canonicalImagesRoot = imagesDir.canonicalPath + File.separator

                ZipInputStream(inputStream.buffered()).use { zip ->
                    var entry = zip.nextEntry
                    while (entry != null) {
                        val entryName = entry.name
                        if (!entry.isDirectory) {
                            if (entryName == "injo-backup.json") {
                                backupJson = zip.bufferedReader(Charsets.UTF_8).readText()
                            } else if (entryName.startsWith("images/")) {
                                val safeName = File(entryName).name
                                if (safeName.isNotEmpty() && safeName != "." && safeName != "..") {
                                    val target = File(imagesDir, safeName)
                                    if (target.canonicalPath.startsWith(canonicalImagesRoot)) {
                                        FileOutputStream(target).use { out -> zip.copyTo(out) }
                                        restoredImages[safeName] = target.absolutePath
                                    }
                                }
                            }
                        }
                        zip.closeEntry()
                        entry = zip.nextEntry
                    }
                }

                if (backupJson == null) {
                    runOnUiThread {
                        callback.error("RESTORE_ERROR", "No injo-backup.json found in archive.", null)
                    }
                    return@Thread
                }

                val payload = mapOf(
                    "json" to backupJson,
                    "restoredImages" to restoredImages,
                )
                runOnUiThread { callback.success(payload) }
            } catch (e: Exception) {
                runOnUiThread {
                    callback.error(
                        "RESTORE_ERROR",
                        e.localizedMessage ?: "Could not read backup archive.",
                        null,
                    )
                }
            }
        }.start()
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
        val targetFile = File(imagesDir, "${UUID.randomUUID()}.webp")
        val format = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            Bitmap.CompressFormat.WEBP_LOSSY
        } else {
            @Suppress("DEPRECATION")
            Bitmap.CompressFormat.WEBP
        }
        try {
            val buffer = ByteArrayOutputStream()
            var quality = INITIAL_WEBP_QUALITY
            while (true) {
                buffer.reset()
                outputBitmap.compress(format, quality, buffer)
                if (buffer.size() <= MAX_IMAGE_BYTES || quality <= MIN_WEBP_QUALITY) {
                    break
                }
                quality = (quality - 10).coerceAtLeast(MIN_WEBP_QUALITY)
            }
            FileOutputStream(targetFile).use { out ->
                buffer.writeTo(out)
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
