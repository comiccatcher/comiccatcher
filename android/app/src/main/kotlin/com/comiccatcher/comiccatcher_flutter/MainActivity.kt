package com.comiccatcher.comiccatcher_flutter

import android.app.Activity
import android.app.UiModeManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.res.Configuration
import android.media.AudioAttributes
import android.media.SoundPool
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.os.ParcelFileDescriptor
import android.os.StatFs
import android.provider.DocumentsContract
import android.provider.DocumentsContract.Document
import android.os.Build
import android.provider.Settings
import android.view.KeyEvent
import android.view.View
import android.view.ViewGroup
import android.view.inputmethod.EditorInfo
import android.view.inputmethod.InputConnection
import android.view.inputmethod.InputMethodManager
import android.widget.FrameLayout
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.Executors

// The library in a folder the user granted (Storage Access Framework):
// Android lets an app read another app's files only through such a grant.
// Dart's side is lib/data/library/granted_folder_store.dart.
class MainActivity : FlutterActivity() {
    private val io = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())
    private var pending: MethodChannel.Result? = null

    // TV mode's interface click (res/raw/ui_click.wav, tool/make_ui_click.py),
    // loaded on the first one asked for; until loaded, clicks are skipped.
    private var sounds: SoundPool? = null
    private var click = 0
    private var clickLoaded = false

    // TV: typing. On low-memory Google TVs (the Chromecast with Google TV)
    // Android refuses a keyboard session to a focused view that isn't a
    // text editor, and FlutterView never says it is one: the keyboard shows
    // but gets no text, and the D-pad moves behind it (flutter/flutter#177360).
    // A tiny view inside FlutterView holds Android's focus in its place and
    // says it is a text editor while a Flutter text field has the focus
    // (Dart tells: lib/ui/keys/tv_text_input.dart), handing the keyboard
    // Flutter's own connection. (The idea is Plezy's; this is our own.)
    private var textEditing = false
    private var editorProxy: View? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler(::onCall)
        // Dart's side is lib/data/platform/television.dart.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, DEVICE_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "isTelevision" -> result.success(isTelevision())
                // The name the device goes by (Settings > Device name on a
                // Google TV), else its model.
                "deviceName" -> result.success(
                    Settings.Global.getString(contentResolver, "device_name")?.takeIf { it.isNotBlank() } ?: Build.MODEL)
                "textEditing" -> {
                    setTextEditing(call.argument<Boolean>("on")!!)
                    result.success(null)
                }
                "click" -> {
                    playClick(call.argument<Double>("volume")!!.toFloat())
                    result.success(null)
                }
                // Settings > Maintenance: the partition holding a path
                // (lib/data/platform/disk_space.dart).
                "diskSpace" -> try {
                    val stat = StatFs(call.argument<String>("path")!!)
                    result.success(mapOf("free" to stat.availableBytes, "total" to stat.totalBytes))
                } catch (e: IllegalArgumentException) {
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    // Some TV remotes (the Mi Box's) send Select with the scan code of a Ctrl
    // or Shift key. Flutter names the key by its scan code, so it sees Ctrl
    // pressed; on the release it finds no Ctrl in the event's modifier state,
    // lets go of its Ctrl, and drops the real release, and Select then looks
    // held. Such a key goes on without its scan code (Flutter then goes by the
    // key code). An event that needs no change goes on as itself: Flutter
    // knows the events it hands back to Android by identity.
    override fun dispatchKeyEvent(event: KeyEvent): Boolean = super.dispatchKeyEvent(withoutModifierScanCode(event))

    private fun withoutModifierScanCode(event: KeyEvent): KeyEvent {
        if (event.scanCode !in MODIFIER_SCAN_CODES || KeyEvent.isModifierKey(event.keyCode) ||
            event.keyCode == KeyEvent.KEYCODE_UNKNOWN
        ) {
            return event
        }
        return KeyEvent(
            event.downTime, event.eventTime, event.action, event.keyCode, event.repeatCount,
            event.metaState, event.deviceId, 0, event.flags, event.source,
        )
    }

    private inner class EditorProxy(private val flutterView: View) : View(flutterView.context) {
        init {
            isFocusable = true
            isFocusableInTouchMode = true
            importantForAccessibility = IMPORTANT_FOR_ACCESSIBILITY_NO
        }

        override fun onCheckIsTextEditor(): Boolean = textEditing

        override fun onCreateInputConnection(outAttrs: EditorInfo): InputConnection? =
            flutterView.onCreateInputConnection(outAttrs)

        // Flutter asks the keyboard for FlutterView; this view vouches for it.
        override fun checkInputConnectionProxy(view: View?): Boolean = view === flutterView
    }

    override fun onStart() {
        super.onStart()
        if (editorProxy != null || !isTelevision()) return
        val flutterView = findViewById<View>(FLUTTER_VIEW_ID) as? ViewGroup ?: return
        // The keys still reach FlutterView first; only Android's focus moves.
        flutterView.descendantFocusability = ViewGroup.FOCUS_AFTER_DESCENDANTS
        val proxy = EditorProxy(flutterView)
        flutterView.addView(proxy, FrameLayout.LayoutParams(1, 1))
        proxy.requestFocus()
        editorProxy = proxy
    }

    /** A Flutter text field took the focus ([on]) or lost it. */
    private fun setTextEditing(on: Boolean) {
        if (on == textEditing) return
        textEditing = on
        val proxy = editorProxy ?: return
        val flutterView = findViewById<View>(FLUTTER_VIEW_ID) ?: return
        val keyboard = getSystemService(Context.INPUT_METHOD_SERVICE) as InputMethodManager
        if (!proxy.hasFocus()) proxy.requestFocus()
        // Flutter may have asked for the keyboard before this news came.
        keyboard.restartInput(flutterView)
        if (on) keyboard.showSoftInput(flutterView, 0)
    }

    /** Plays the interface click at [volume] (0 to 1). */
    private fun playClick(volume: Float) {
        val pool = sounds ?: SoundPool.Builder()
            .setMaxStreams(CLICK_STREAMS)
            .setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ASSISTANCE_SONIFICATION)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build()
            )
            .build()
            .also {
                sounds = it
                it.setOnLoadCompleteListener { _, _, status -> clickLoaded = status == 0 }
                click = it.load(this, R.raw.ui_click, 1)
            }
        if (clickLoaded) pool.play(click, volume, volume, 1, 0, 1f)
    }

    override fun onDestroy() {
        sounds?.release()
        sounds = null
        super.onDestroy()
    }

    /**
     * Android TV, Google TV and Fire TV: the television UI mode, or a TV's
     * features (some boxes report another mode). Never a car, whatever its
     * image claims. Having no touchscreen is not enough (a Chromebook).
     */
    private fun isTelevision(): Boolean {
        if (packageManager.hasSystemFeature(PackageManager.FEATURE_AUTOMOTIVE)) return false
        val modes = getSystemService(Context.UI_MODE_SERVICE) as UiModeManager
        @Suppress("DEPRECATION") // FEATURE_TELEVISION: older TVs report it alone.
        return modes.currentModeType == Configuration.UI_MODE_TYPE_TELEVISION ||
            packageManager.hasSystemFeature(PackageManager.FEATURE_LEANBACK) ||
            packageManager.hasSystemFeature(PackageManager.FEATURE_TELEVISION) ||
            packageManager.hasSystemFeature(FIRE_TV_FEATURE)
    }

    private fun onCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "pick" -> pick(call.argument<String>("initial"), result)
            // Google TV has no folder chooser (the pick would only say so).
            "hasChooser" -> result.success(Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).resolveActivity(packageManager) != null)
            "available" -> result.success(available(Uri.parse(call.argument<String>("tree")!!)))
            "list" -> background(result) { list(Uri.parse(call.argument<String>("tree")!!)) }
            "size" -> background(result) { size(Uri.parse(call.argument<String>("uri")!!)) }
            "openFd" -> background(result) {
                contentResolver.openFileDescriptor(Uri.parse(call.argument<String>("uri")!!), "r")!!.detachFd()
            }
            "closeFd" -> {
                ParcelFileDescriptor.adoptFd(call.argument<Int>("fd")!!).close()
                result.success(null)
            }
            "delete" -> background(result) {
                DocumentsContract.deleteDocument(contentResolver, Uri.parse(call.argument<String>("uri")!!))
            }
            "copyIn" -> background(result) {
                copyIn(Uri.parse(call.argument<String>("tree")!!), call.argument<String>("path")!!, call.argument<String>("name")!!)
            }
            else -> result.notImplemented()
        }
    }

    /** Runs [work] off the main thread; its value (or error) goes back on it. */
    private fun background(result: MethodChannel.Result, work: () -> Any?) {
        io.execute {
            try {
                val value = work()
                main.post { result.success(value) }
            } catch (e: Exception) {
                main.post { result.error("io", e.message ?: e.toString(), null) }
            }
        }
    }

    // ---- Picking: Android's folder chooser, then a grant that lasts ----

    private fun pick(initial: String?, result: MethodChannel.Result) {
        pending?.success(null)
        pending = result
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).addFlags(GRANT_FLAGS or Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION)
        if (initial != null) intent.putExtra(DocumentsContract.EXTRA_INITIAL_URI, Uri.parse(initial))
        startActivityForResult(intent, PICK_REQUEST)
    }

    @Deprecated("The Activity Result API needs a ComponentActivity; FlutterActivity is not one.")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != PICK_REQUEST) return
        val result = pending ?: return
        pending = null
        val tree = data?.data
        if (resultCode != Activity.RESULT_OK || tree == null) {
            result.success(null)
            return
        }
        contentResolver.takePersistableUriPermission(tree, GRANT_FLAGS)
        // One library: grants for folders no longer used are given back
        // (Android caps how many an app may hold).
        for (p in contentResolver.persistedUriPermissions) {
            if (p.uri != tree) contentResolver.releasePersistableUriPermission(p.uri, GRANT_FLAGS)
        }
        result.success(tree.toString())
    }

    private fun available(tree: Uri): Boolean =
        contentResolver.persistedUriPermissions.any { it.uri == tree && it.isReadPermission } &&
            try {
                contentResolver.query(rootDocument(tree), arrayOf(Document.COLUMN_DOCUMENT_ID), null, null, null)
                    ?.use { it.moveToFirst() } ?: false
            } catch (e: Exception) {
                false
            }

    // ---- Reading the folder ----

    /** Everything under [tree], recursively; hidden entries and their contents left out. */
    private fun list(tree: Uri): List<Map<String, Any>> {
        val out = mutableListOf<Map<String, Any>>()
        fun walk(docId: String, prefix: String) {
            val children = DocumentsContract.buildChildDocumentsUriUsingTree(tree, docId)
            contentResolver.query(children, COLUMNS, null, null, null)?.use { c ->
                while (c.moveToNext()) {
                    val id = c.getString(0)
                    val name = c.getString(1) ?: continue
                    if (name.startsWith(".")) continue
                    val isDir = c.getString(2) == Document.MIME_TYPE_DIR
                    val rel = prefix + name
                    out.add(mapOf(
                        "id" to DocumentsContract.buildDocumentUriUsingTree(tree, id).toString(),
                        "relPath" to rel,
                        "isDir" to isDir,
                        "size" to (if (c.isNull(3)) 0L else c.getLong(3)),
                        "modifiedMs" to (if (c.isNull(4)) 0L else c.getLong(4)),
                    ))
                    if (isDir) walk(id, "$rel/")
                }
            }
        }
        walk(DocumentsContract.getTreeDocumentId(tree), "")
        return out
    }

    private fun size(uri: Uri): Long? =
        contentResolver.query(uri, arrayOf(Document.COLUMN_SIZE), null, null, null)?.use {
            if (it.moveToFirst() && !it.isNull(0)) it.getLong(0) else null
        }

    // ---- Writing: a finished download copied in ----

    /** Copies the file at [path] into [tree]'s top as [name] (Android picks a free name); returns the new document. */
    private fun copyIn(tree: Uri, path: String, name: String): String {
        val doc = DocumentsContract.createDocument(contentResolver, rootDocument(tree), BINARY_MIME, name)
            ?: throw IllegalStateException("Could not create $name")
        try {
            File(path).inputStream().use { input ->
                contentResolver.openOutputStream(doc)!!.use { input.copyTo(it) }
            }
        } catch (e: Exception) {
            DocumentsContract.deleteDocument(contentResolver, doc)
            throw e
        }
        return doc.toString()
    }

    private fun rootDocument(tree: Uri): Uri =
        DocumentsContract.buildDocumentUriUsingTree(tree, DocumentsContract.getTreeDocumentId(tree))

    companion object {
        private const val CHANNEL = "comiccatcher/library"
        private const val DEVICE_CHANNEL = "comiccatcher/device"
        private const val PICK_REQUEST = 4711
        private const val CLICK_STREAMS = 2

        private const val FIRE_TV_FEATURE = "amazon.hardware.fire_tv"

        // Linux scan codes of Ctrl, Shift and Alt (left and right).
        private val MODIFIER_SCAN_CODES = setOf(29, 97, 42, 54, 56, 100)
        private const val GRANT_FLAGS = Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION

        // Any bytes: the provider keeps the name as given (a known type
        // could get an extension added).
        private const val BINARY_MIME = "application/octet-stream"
        private val COLUMNS = arrayOf(
            Document.COLUMN_DOCUMENT_ID,
            Document.COLUMN_DISPLAY_NAME,
            Document.COLUMN_MIME_TYPE,
            Document.COLUMN_SIZE,
            Document.COLUMN_LAST_MODIFIED,
        )
    }
}
