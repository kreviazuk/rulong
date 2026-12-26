package com.godot.game;

import android.Manifest;
import android.app.Activity;
import android.app.ActivityManager;
import android.content.Context;
import android.content.pm.PackageManager;
import android.media.AudioFormat;
import android.media.AudioRecord;
import android.media.MediaRecorder;
import android.os.SystemClock;
import java.io.File;
import java.io.FileOutputStream;
import java.io.InputStream;
import java.nio.charset.StandardCharsets;
import java.util.concurrent.Executors;
import java.util.concurrent.ScheduledExecutorService;
import java.util.concurrent.ScheduledFuture;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.atomic.AtomicInteger;
import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.UsedByGodot;
import org.json.JSONObject;
import org.vosk.LibVosk;
import org.vosk.LogLevel;
import org.vosk.Model;
import org.vosk.Recognizer;
import org.vosk.android.StorageService;

/** All recognition and dialogue run locally. No recordings are written to storage. */
public final class MapleVoice extends GodotPlugin {
    private static final int REQUEST = 7946;
    private enum MicMode { MANUAL, PREPARE, CAFE }
    private static final String ENGLISH = "vosk-model-small-en-us-0.15";
    private static final String FILE = "maple-qwen-74a4da8c.gguf";
    private static final long BYTES = 491400032L;
    // The coast installer checks the digest before atomically publishing this file.
    private static final String QWEN3 = "Qwen3-4B-Q4_K_M.gguf";
    private static final long QWEN3_BYTES = 2497280256L;
    private static native byte[] generate(String path, String prompt);
    private static native void interrupt();
    private static native void unload();
    private final ScheduledExecutorService executor = Executors.newSingleThreadScheduledExecutor();
    private ScheduledFuture<?> idleRelease;
    private long retryAfter;
    private volatile String replyModel = "";
    private final AtomicInteger request = new AtomicInteger();
    private volatile String state = "";
    private volatile String partial = "";
    private boolean paused;
    private int permissionCode;
    private MicMode permissionMode;
    private volatile boolean loaded;
    private volatile boolean stop;
    private volatile boolean closed;
    private Model model;
    public MapleVoice(Godot engine) { super(engine); }
    @Override public String getPluginName() { return "MapleVoice"; }
    @UsedByGodot public String poll() { return state; }
    @UsedByGodot public String partial_text() { return partial; }
    @UsedByGodot public String chat_model() { return replyModel; }
    private synchronized void publish(int id, String status) {
        if (request.get()!=id || closed) return;
        partial="";
        state=status;
    }
    private synchronized void showPartial(int id, String text) {
        if (request.get()==id && !closed && !stop) partial=text;
    }
    @UsedByGodot public synchronized void cancel() {
        request.incrementAndGet();
        stop=true;
        if (loaded) interrupt();
        partial="";
        permissionMode=null;
        state="";
    }
    @UsedByGodot public void finish() { stop=true; }
    private synchronized void releaseLater() {
        if (closed || !loaded) return;
        if (idleRelease!=null) idleRelease.cancel(false);
        idleRelease=executor.schedule(MapleVoice::unload,90,TimeUnit.SECONDS);
    }
    @Override public synchronized void onMainPause() {
        if (closed) return;
        paused=true;
        if (!"permission".equals(state)) cancel();
        if (idleRelease!=null) idleRelease.cancel(false);
        executor.execute(() -> { if (loaded) unload(); });
    }
    @Override public synchronized void onMainResume() { paused=false; }
    @Override public synchronized void onMainDestroy() {
        if (closed) return;
        closed=true;
        cancel();
        if (idleRelease!=null) idleRelease.cancel(false);
        executor.execute(() -> {
            if (loaded) unload();
            if (model!=null) model.close();
        });
        executor.shutdown();
    }
    @Override public synchronized void onMainRequestPermissionsResult(int req, String[] permissions, int[] results) {
        if (closed || req!=permissionCode || permissionMode==null || !"permission".equals(state)) return;
        MicMode mode=permissionMode;
        permissionMode=null;
        if (results.length==0 || results[0]!=PackageManager.PERMISSION_GRANTED) {
            state="denied";
        } else if (mode==MicMode.PREPARE) {
            Activity activity=getActivity();
            if (activity==null) { state="error"; return; }
            startMicWorker(request.get(),activity.getApplicationContext(),mode);
        } else {
            // Manual recording still needs a fresh tap after the permission dialog.
            state="granted";
        }
    }
    @UsedByGodot public void listen() { beginMic(MicMode.MANUAL); }
    @UsedByGodot public void prepare_mic() { beginMic(MicMode.PREPARE); }
    @UsedByGodot public void listen_cafe() { beginMic(MicMode.CAFE); }
    private synchronized void beginMic(MicMode mode) {
        if (closed) return;
        cancel();
        final int id=request.get();
        Activity activity=getActivity();
        if (activity==null || paused) { state="error"; return; }
        if (activity.checkSelfPermission(Manifest.permission.RECORD_AUDIO)!=PackageManager.PERMISSION_GRANTED) {
            if (mode==MicMode.CAFE) { state="denied"; return; }
            // A delayed response from a cancelled session must not resume a new session.
            final int code=REQUEST+(id & 255);
            permissionCode=code;
            permissionMode=mode;
            state="permission";
            activity.runOnUiThread(() -> {
                if (request.get()==id && !activity.isFinishing()) {
                    activity.requestPermissions(new String[]{Manifest.permission.RECORD_AUDIO},code);
                }
            });
            return;
        }
        startMicWorker(id,activity.getApplicationContext(),mode);
    }
    private void startMicWorker(int id, Context ctx, MicMode mode) {
        stop=false;
        state="loading";
        executor.execute(() -> {
            AudioRecord audio=null;
            try {
                if (id!=request.get()) return;
                if (model==null) {
                    LibVosk.setLogLevel(LogLevel.WARNINGS);
                    model=new Model(StorageService.sync(ctx,ENGLISH,"speech"));
                }
                if (id!=request.get() || stop) return;
                // Preparing the first turn never creates a recorder or samples audio.
                if (mode==MicMode.PREPARE) { publish(id,"ready"); return; }
                int minimum=AudioRecord.getMinBufferSize(16000,AudioFormat.CHANNEL_IN_MONO,AudioFormat.ENCODING_PCM_16BIT);
                if (minimum<=0) { publish(id,"error"); return; }
                audio=new AudioRecord(MediaRecorder.AudioSource.VOICE_RECOGNITION,16000,
                        AudioFormat.CHANNEL_IN_MONO,AudioFormat.ENCODING_PCM_16BIT,Math.max(16384,2*minimum));
                try (Recognizer r=new Recognizer(model,16000f)) {
                    if (id!=request.get() || stop) return;
                    audio.startRecording();
                    if (audio.getRecordingState()!=AudioRecord.RECORDSTATE_RECORDING) {publish(id,"error");return;}
                    publish(id,"listening");
                    short[] data=new short[1600];
                    String result="";
                    long until=SystemClock.elapsedRealtime()+12000;
                    long nextPartial=0;
                    while (id==request.get() && !stop && SystemClock.elapsedRealtime()<until) {
                        int n=audio.read(data,0,data.length);
                        if (n<0) {publish(id,"error");return;}
                        if (n==0) continue;
                        if (r.acceptWaveForm(data,n)) {
                            result=new JSONObject(r.getResult()).optString("text","").trim();
                            if (!result.isEmpty()) break;
                            showPartial(id,"");
                        } else if (mode==MicMode.CAFE && SystemClock.elapsedRealtime()>=nextPartial) {
                            nextPartial=SystemClock.elapsedRealtime()+200;
                            showPartial(id,new JSONObject(r.getPartialResult()).optString("partial","").trim());
                        }
                    }
                    if (id!=request.get()) return;
                    if (result.isEmpty()) result=new JSONObject(r.getFinalResult()).optString("text","").trim();
                    // Release capture before Godot is allowed to play the next line.
                    audio.stop();
                    publish(id,result.isEmpty()?"empty":"heard:"+result);
                }
            } catch (Exception | LinkageError failure) { publish(id,"error"); }
            finally {
                if (audio!=null) {
                    if (audio.getRecordingState()==AudioRecord.RECORDSTATE_RECORDING) audio.stop();
                    audio.release();
                }
            }
        });
    }
    private static boolean lowMemory(Context ctx) {
        ActivityManager manager=(ActivityManager)ctx.getSystemService(Context.ACTIVITY_SERVICE);
        ActivityManager.MemoryInfo info=new ActivityManager.MemoryInfo();
        manager.getMemoryInfo(info);
        return info.lowMemory;
    }
    private boolean answer(int id, File file, String prompt, String name) {
        if (request.get()!=id) return false;
        String reply=new String(generate(file.getPath(),prompt),StandardCharsets.UTF_8).trim();
        if (reply.isEmpty() || request.get()!=id) return false;
        replyModel=name;
        publish(id,"answer:"+reply);
        return true;
    }
    @UsedByGodot public synchronized void ask(String prompt) {
        if (closed) return;
        cancel();
        final int id=request.get();
        state="thinking";
        Context ctx=getContext().getApplicationContext();
        executor.execute(() -> {
            try {
                if (request.get()!=id) return;
                File large=new File(ctx.getNoBackupFilesDir(),QWEN3);
                boolean installed=large.isFile() && large.length()==QWEN3_BYTES && large.canRead();
                if (BuildConfig.MAPLE_COAST && !installed) {
                    publish(id,"model_missing");
                    return;
                }
                if (!loaded) {System.loadLibrary("maplechat"); loaded=true;}
                if (installed && SystemClock.elapsedRealtime()>=retryAfter && !lowMemory(ctx)) {
                    if (answer(id,large,prompt,"Qwen3-4B") || request.get()!=id) return;
                    // Avoid repeatedly loading a failing model on consecutive turns.
                    retryAfter=SystemClock.elapsedRealtime()+60000;
                    unload();
                }
                if (request.get()!=id) return;
                // A coast upgrade may still have a previous small model on disk.
                // Leave it untouched and use scripted dialogue on failure.
                if (BuildConfig.MAPLE_COAST) { publish(id,"model_error"); return; }
                File file=new File(ctx.getNoBackupFilesDir(),FILE);
                if (file.length()!=BYTES) {
                    File temp=new File(ctx.getNoBackupFilesDir(),FILE+".tmp");
                    try (InputStream src=ctx.getAssets().open(FILE); FileOutputStream out=new FileOutputStream(temp)) {
                        byte[] buf=new byte[256*1024];
                        int n;
                        while ((n=src.read(buf))!=-1) {
                            if (request.get()!=id) return;
                            out.write(buf,0,n);
                        }
                    } finally { if (temp.length()!=BYTES) temp.delete(); }
                    if (temp.length()!=BYTES || !temp.renameTo(file)) {publish(id,"model_error");return;}
                }
                if (!answer(id,file,prompt,"Qwen2.5-0.5B")) publish(id,"model_error");
            } catch (Exception | LinkageError failure) { publish(id,"model_error"); }
            finally { releaseLater(); }
        });
    }
}
