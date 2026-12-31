@file:OptIn(androidx.compose.foundation.ExperimentalFoundationApi::class)
package it.personale.fotoswipe

import android.Manifest
import android.content.*
import android.net.Uri
import android.os.*
import android.provider.MediaStore
import android.widget.VideoView
import androidx.activity.ComponentActivity
import androidx.activity.compose.*
import androidx.activity.result.IntentSenderRequest
import androidx.activity.result.contract.ActivityResultContracts.*
import androidx.compose.foundation.*
import androidx.compose.foundation.gestures.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.*
import androidx.compose.foundation.lazy.grid.*
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.*
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.*
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.*
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.*
import androidx.compose.ui.viewinterop.AndroidView
import coil.ImageLoader
import coil.compose.AsyncImage
import coil.decode.VideoFrameDecoder
import kotlinx.coroutines.*
import java.text.SimpleDateFormat
import java.util.*

data class Item(val id: Long, val uri: Uri, val date: Long, val video: Boolean, val mime: String, val name: String, val fav: Boolean) {
    val key get() = id.toString()
    val month: String get() = SimpleDateFormat("yyyy-MM", Locale.US).format(Date(date))
}

fun load(c: Context): List<Item> {
    val out = mutableListOf<Item>()
    for (video in listOf(false, true)) {
        val base = if (video) MediaStore.Video.Media.EXTERNAL_CONTENT_URI else MediaStore.Images.Media.EXTERNAL_CONTENT_URI
        val cols = arrayOf("_id", "datetaken", "date_added", "mime_type", "_display_name", "relative_path", "is_favorite")
        c.contentResolver.query(base, cols, null, null, null)?.use {
            while (it.moveToNext()) {
                // le copie esportate non devono ricomparire
                if (it.getString(5)?.startsWith("Download/FotoSwipe/") == true) continue
                val date = it.getLong(1).takeIf { d -> d > 0 } ?: (it.getLong(2) * 1000)
                out += Item(it.getLong(0), ContentUris.withAppendedId(base, it.getLong(0)), date, video, it.getString(3) ?: "image/jpeg", it.getString(4) ?: "file", it.getInt(6) == 1)
            }
        }
    }
    return out.sortedByDescending { it.date }
}

fun export(c: Context, items: List<Item>, month: String): String {
    val r = c.contentResolver
    val downloads = MediaStore.Downloads.EXTERNAL_CONTENT_URI
    val dir = "Download/FotoSwipe/$month/"
    var errors = 0
    runCatching { r.delete(downloads, "relative_path=?", arrayOf(dir)) }
    for (i in items) {
        var dest: Uri? = null
        try {
            val v = ContentValues().apply {
                put("_display_name", "${i.id}_${i.name}"); put("mime_type", i.mime); put("relative_path", dir)
            }
            dest = r.insert(downloads, v)!!
            val src = if (i.video) i.uri else runCatching { MediaStore.setRequireOriginal(i.uri) }.getOrDefault(i.uri)
            r.openInputStream(src)!!.use { a -> r.openOutputStream(dest)!!.use { b -> a.copyTo(b) } }
        } catch (e: Exception) { errors++; dest?.let { r.delete(it, null, null) } }
    }
    return if (errors == 0) "Fatto: $dir" else "Finito con $errors errori: riprova"
}

fun title(m: String): String = SimpleDateFormat("LLLL yyyy", Locale.ITALY)
    .format(SimpleDateFormat("yyyy-MM", Locale.US).parse(m)!!).replaceFirstChar { it.uppercase() }

fun share(c: Context, i: Item) {
    val s = Intent(Intent.ACTION_SEND).setType(if (i.video) "video/*" else i.mime)
        .putExtra(Intent.EXTRA_STREAM, i.uri).addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
    s.clipData = ClipData.newRawUri("", i.uri)
    c.startActivity(Intent.createChooser(s, "Condividi"))
}

class MainActivity : ComponentActivity() {
    override fun onCreate(b: Bundle?) {
        super.onCreate(b)
        setContent { MaterialTheme(colorScheme = darkColorScheme()) { App() } }
    }
}

class Saved(c: Context, private val name: String) {
    private val p = c.getSharedPreferences("s", 0)
    var set by mutableStateOf(p.getStringSet(name, emptySet())!!.toSet())
        private set
    fun put(v: Set<String>) { set = v; p.edit().putStringSet(name, v).apply() }
}

@Composable fun App() {
    val c = LocalContext.current
    val kept = remember { Saved(c, "kept") }
    val trash = remember { Saved(c, "trash") }
    val onPC = remember { Saved(c, "pc") }
    var items by remember { mutableStateOf(listOf<Item>()) }
    var month by remember { mutableStateOf<String?>(null) }
    var grid by remember { mutableStateOf<Boolean?>(null) } // true = solo scartate
    var status by remember { mutableStateOf("") }
    var busy by remember { mutableStateOf(false) }
    var open by remember { mutableStateOf<String?>(null) }
    var confirmRestart by remember { mutableStateOf(false) }
    val scope = rememberCoroutineScope()
    val loader = remember { ImageLoader.Builder(c).components { add(VideoFrameDecoder.Factory()) }.build() }
    fun reload() { scope.launch { items = withContext(Dispatchers.IO) { load(c) } } }
    val ask = rememberLauncherForActivityResult(RequestMultiplePermissions()) { reload() }
    val delete = rememberLauncherForActivityResult(StartIntentSenderForResult()) { reload() }
    LaunchedEffect(Unit) {
        ask.launch((if (Build.VERSION.SDK_INT >= 33) arrayOf(Manifest.permission.READ_MEDIA_IMAGES, Manifest.permission.READ_MEDIA_VIDEO)
            else arrayOf(Manifest.permission.READ_EXTERNAL_STORAGE)) + Manifest.permission.ACCESS_MEDIA_LOCATION)
    }
    val view = LocalView.current
    LaunchedEffect(busy) { view.keepScreenOn = busy }
    BackHandler(month != null) { if (open != null) open = null else if (grid != null) grid = null else { month = null; status = "" } }

    @Composable fun Pic(i: Item, m: Modifier, fit: Boolean = false) =
        AsyncImage(i.uri, null, loader, m, contentScale = if (fit) ContentScale.Fit else ContentScale.Crop)

    Box(Modifier.fillMaxSize().background(Brush.linearGradient(listOf(Color(0xFF2B2060), Color(0xFF111114), Color(0xFF3A1838)))).safeDrawingPadding().padding(16.dp)) {
        CompositionLocalProvider(LocalContentColor provides Color.White) {
            val m = month
            val all = items.filter { it.month == m }.asReversed()
            if (m == null) {
                LazyColumn(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                    item { Text("Le mie foto", fontSize = 32.sp, fontWeight = FontWeight.Bold) }
                    if (status.isNotEmpty()) item { Text(status) }
                    items.groupBy { it.month.take(4) }.forEach { (year, inYear) ->
                    item {
                        Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
                            Text(year, Modifier.weight(1f), fontSize = 24.sp, fontWeight = FontWeight.Bold)
                            TextButton({
                                busy = true
                                scope.launch {
                                    var bad = 0
                                    for ((id, list) in inYear.groupBy { it.month }) {
                                        status = "Esporto ${title(id)}…"
                                        val r = withContext(Dispatchers.IO) { export(c, list, "$year/$id") }
                                        if (!r.startsWith("Fatto")) bad++
                                    }
                                    status = if (bad == 0) "Fatto: Download/FotoSwipe/$year" else "$bad mesi con errori: riprova"
                                    busy = false
                                }
                            }, enabled = !busy) { Text("⬇ Salva anno") }
                        }
                    }
                    items(inYear.groupBy { it.month }.toList()) { (id, list) ->
                        Row(Modifier.fillMaxWidth().clip(RoundedCornerShape(20.dp)).background(Color.White.copy(0.1f))
                            .combinedClickable(onLongClick = { onPC.put(if (id in onPC.set) onPC.set - id else onPC.set + id) }) { month = id }
                            .padding(12.dp), verticalAlignment = Alignment.CenterVertically) {
                            Pic(list[0], Modifier.size(64.dp).clip(RoundedCornerShape(14.dp)))
                            Column(Modifier.weight(1f).padding(start = 14.dp)) { Text(title(id), fontWeight = FontWeight.Bold); Text("${list.size} elementi") }
                            if (list.all { it.key in kept.set || it.key in trash.set }) Text("✅", fontSize = 22.sp)
                            if (id in onPC.set) Text("💻", fontSize = 22.sp)
                        }
                    }
                    }
                    item { Text("Tieni premuto un mese per segnarlo come salvato sul PC", fontSize = 12.sp) }
                }
            } else if (all.any { it.key == open }) {
                val i = all.first { it.key == open }
                Column(horizontalAlignment = Alignment.CenterHorizontally) {
                    Row(Modifier.fillMaxWidth(), Arrangement.SpaceBetween) {
                        TextButton({ open = null }) { Text("Chiudi") }
                        TextButton({ share(c, i) }) { Text("Condividi") }
                    }
                    Box(Modifier.weight(1f).fillMaxWidth(), Alignment.Center) {
                        if (i.video) {
                            var player by remember { mutableStateOf<VideoView?>(null) }
                            AndroidView({ VideoView(it).apply { setVideoURI(i.uri); seekTo(1); player = this } })
                            Box(Modifier.fillMaxSize().clickable { player?.let { if (it.isPlaying) it.pause() else it.start() } }, Alignment.BottomCenter) { Text("Tocca per avviare o fermare") }
                        } else Pic(i, Modifier.fillMaxSize(), fit = true)
                    }
                    Text(if (i.key in trash.set) "Scelta attuale: scartata" else if (i.key in kept.set) "Scelta attuale: tenuta" else "Ancora da rivedere")
                    Row(horizontalArrangement = Arrangement.spacedBy(32.dp)) {
                        Button({ kept.put(kept.set - i.key); trash.put(trash.set + i.key); open = null }) { Text("🗑 Scarta") }
                        Button({ trash.put(trash.set - i.key); kept.put(kept.set + i.key); open = null }) { Text("❤ Tieni") }
                    }
                }
            } else if (grid != null) {
                val shown = all.filter { grid == false || it.key in trash.set }
                Column {
                    if (grid == true) Button({
                        val req = MediaStore.createTrashRequest(c.contentResolver, shown.take(2000).map { it.uri }, true)
                        delete.launch(IntentSenderRequest.Builder(req.intentSender).build())
                    }, enabled = shown.isNotEmpty()) { Text("Elimina tutte") }
                    LazyVerticalGrid(GridCells.Fixed(3), horizontalArrangement = Arrangement.spacedBy(2.dp), verticalArrangement = Arrangement.spacedBy(2.dp)) {
                        items(shown, key = { it.key }) { i ->
                            Pic(i, Modifier.aspectRatio(1f).clickable { open = i.key })
                        }
                    }
                }
            } else {
                val history = remember(m) { mutableStateListOf<String>() }
                val pending = all.filter { it.key !in kept.set && it.key !in trash.set }
                val haptic = LocalHapticFeedback.current
                var x by remember { mutableFloatStateOf(0f) }
                fun decide(i: Item, keep: Boolean) {
                    haptic.performHapticFeedback(HapticFeedbackType.LongPress)
                    history.add(i.key); x = 0f
                    if (keep) kept.put(kept.set + i.key) else trash.put(trash.set + i.key)
                }
                fun undo() { history.removeLastOrNull()?.let { kept.put(kept.set - it); trash.put(trash.set - it) } }
                Column(horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
                        Text(title(m), Modifier.weight(1f), fontSize = 20.sp, fontWeight = FontWeight.Bold)
                        TextButton({ grid = false }) { Text("Griglia") }
                        TextButton({ busy = true; status = "Esporto…"; scope.launch { status = withContext(Dispatchers.IO) { export(c, all, m) }; busy = false } }, enabled = !busy) { Text("⬇ Salva") }
                    }
                    LinearProgressIndicator({ (all.size - pending.size) / maxOf(all.size, 1).toFloat() }, Modifier.fillMaxWidth())
                    Text("Da rivedere: ${pending.size}")
                    val i = pending.firstOrNull()
                    Box(Modifier.weight(1f).fillMaxWidth(), Alignment.Center) {
                        if (i == null) Text("Mese completato 🎉", fontSize = 26.sp)
                        else key(i.id) {
                            var player by remember { mutableStateOf<VideoView?>(null) }
                            Box(Modifier.fillMaxSize().graphicsLayer { translationX = x; rotationZ = x / 60 }
                                .clip(RoundedCornerShape(28.dp)).background(Color.Black)
                                .border(4.dp, if (x > 100) Color.Green else if (x < -100) Color.Red else if (i.video) Color(0xFFFF9800) else Color.Transparent, RoundedCornerShape(28.dp))) {
                                if (i.video) AndroidView({ VideoView(it).apply { setVideoURI(i.uri); seekTo(1); player = this } }, Modifier.align(Alignment.Center))
                                else Pic(i, Modifier.fillMaxSize(), fit = true)
                                // strato trasparente per swipe e play/pausa
                                Box(Modifier.fillMaxSize()
                                    .pointerInput(Unit) { detectTapGestures { player?.let { if (it.isPlaying) it.pause() else it.start() } } }
                                    .pointerInput(Unit) { detectHorizontalDragGestures(
                                        onDragEnd = { if (x > 250) decide(i, true) else if (x < -250) decide(i, false) else x = 0f },
                                        onDragCancel = { x = 0f }) { _, d -> x += d } })
                                FilledTonalButton({ share(c, i) }, Modifier.align(Alignment.TopEnd).padding(10.dp)) { Text("Condividi") }
                                if (i.fav) Text("\u2665\uFE0E", Modifier.align(Alignment.BottomEnd).padding(18.dp), color = Color.White, fontSize = 36.sp)
                                if (i.video) Text("▶ VIDEO · tocca", Modifier.padding(14.dp).background(Color(0xFFFF9800), RoundedCornerShape(50)).padding(14.dp, 8.dp), fontWeight = FontWeight.Bold)
                                if (kotlin.math.abs(x) > 100) Text(if (x > 0) "TIENI" else "ELIMINA", Modifier.align(Alignment.Center)
                                    .background(if (x > 0) Color(0xFF2E7D32) else Color.Red, RoundedCornerShape(50)).padding(24.dp, 12.dp), fontSize = 30.sp)
                            }
                        }
                    }
                    Row(Modifier.fillMaxWidth(), Arrangement.SpaceBetween, Alignment.CenterVertically) {
                        @Composable fun Peek(p: Item?, label: String) = Column(horizontalAlignment = Alignment.CenterHorizontally) {
                            Box(Modifier.size(56.dp).clip(RoundedCornerShape(12.dp)).background(Color.White.copy(0.1f))) { p?.let { Pic(it, Modifier.fillMaxSize()) } }
                            Text(label, fontSize = 11.sp)
                        }
                        Peek(i?.let { all.take(all.indexOf(it)).lastOrNull { p -> p.key !in trash.set } }, "Prima")
                        FilledTonalButton({ i?.let { decide(it, false) } }) { Text("🗑") }
                        FilledTonalButton({ undo() }, enabled = history.isNotEmpty()) { Text("↩") }
                        FilledTonalButton({ i?.let { decide(it, true) } }) { Text("❤") }
                        Peek(pending.getOrNull(1), "Dopo")
                    }
                    TextButton({ grid = true }) { Text("Scartate (${all.count { it.key in trash.set }})") }
                    if (all.any { it.key in kept.set }) TextButton({ confirmRestart = true }) { Text("Ricomincia il mese") }
                    if (confirmRestart) AlertDialog(
                        onDismissRequest = { confirmRestart = false },
                        title = { Text("Rivedere di nuovo le foto tenute?") },
                        confirmButton = { TextButton({ kept.put(kept.set - all.map { it.key }.toSet()); history.clear(); confirmRestart = false }) { Text("Ricomincia") } },
                        dismissButton = { TextButton({ confirmRestart = false }) { Text("Annulla") } })
                    if (status.isNotEmpty()) Text(status, fontSize = 12.sp)
                }
            }
        }
    }
}
