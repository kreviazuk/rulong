package com.godot.game;

import android.Manifest;
import android.app.Activity;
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
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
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
    private static final String ENGLISH = "vosk-model-small-en-us-0.15";
    private static final String FILE = "maple-qwen-74a4da8c.gguf";
    private static final long BYTES = 491400032L;
    private static native byte[] generate(String path, String prompt);
    private static native void interrupt();
    private final ExecutorService executor = Executors.newSingleThreadExecutor();
    private final AtomicInteger request = new AtomicInteger();
    private volatile String state = "";
    private volatile boolean loaded;
    private volatile boolean stop;
    private volatile boolean closed;
    private Model model;
    public MapleVoice(Godot engine) { super(engine); }
    @Override public String getPluginName() { return "MapleVoice"; }
    @UsedByGodot public String poll() { return state; }
    private synchronized void publish(int id, String status) {
        if (request.get()==id && !closed) state=status;
    }
    @UsedByGodot public synchronized void cancel() {
        request.incrementAndGet();
        stop=true;
        if (loaded) interrupt();
        state="";
    }
    @UsedByGodot public void finish() { stop=true; }
    @Override public void onMainPause() { if (!"permission".equals(state)) cancel(); }
    @Override public synchronized void onMainDestroy() {
        closed=true;
        cancel();
        executor.execute(() -> { if (model!=null) model.close(); });
        executor.shutdown();
    }
    @Override public void onMainRequestPermissionsResult(int req, String[] permissions, int[] results) {
        if (req==REQUEST && "permission".equals(state)) {
            state=results.length>0 && results[0]==PackageManager.PERMISSION_GRANTED ? "granted" : "denied";
        }
    }
    @UsedByGodot public synchronized void listen() {
        if (closed) return;
        cancel();
        final int id=request.get();
        Activity activity=getActivity();
        if (activity==null) { state="error"; return; }
        if (activity.checkSelfPermission(Manifest.permission.RECORD_AUDIO)!=PackageManager.PERMISSION_GRANTED) {
            state="permission";
            activity.runOnUiThread(() -> {
                if (request.get()==id && !activity.isFinishing()) {
                    activity.requestPermissions(new String[]{Manifest.permission.RECORD_AUDIO},REQUEST);
                }
            });
            return;
        }
        stop=false;
        state="loading";
        final Context ctx=activity.getApplicationContext();
        executor.execute(() -> {
            AudioRecord audio=null;
            try {
                if (model==null) {
                    LibVosk.setLogLevel(LogLevel.WARNINGS);
                    model=new Model(StorageService.sync(ctx,ENGLISH,"speech"));
                }
                if (id!=request.get() || stop) return;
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
                    while (id==request.get() && !stop && SystemClock.elapsedRealtime()<until) {
                        int n=audio.read(data,0,data.length);
                        if (n<0) {publish(id,"error");return;}
                        if (n==0) continue;
                        if (r.acceptWaveForm(data,n)) {
                            result=new JSONObject(r.getResult()).optString("text","").trim();
                            if (!result.isEmpty()) break;
                        }
                    }
                    if (id!=request.get()) return;
                    if (result.isEmpty()) result=new JSONObject(r.getFinalResult()).optString("text","").trim();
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
    @UsedByGodot public synchronized void ask(String prompt) {
        if (closed) return;
        cancel();
        final int id=request.get();
        state="thinking";
        Context ctx=getContext().getApplicationContext();
        executor.execute(() -> {
            try {
                if (!loaded) {System.loadLibrary("maplechat"); loaded=true;}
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
                if (request.get()!=id) return;
                String reply=new String(generate(file.getPath(),prompt),StandardCharsets.UTF_8).trim();
                publish(id,reply.isEmpty()?"model_error":"answer:"+reply);
            } catch (Exception | LinkageError failure) { publish(id,"model_error"); }
        });
    }
}
