package com.afterhours.phone;

import android.Manifest;
import android.app.Activity;
import android.content.Context;
import android.content.pm.PackageManager;
import android.graphics.Bitmap;
import android.graphics.ImageFormat;
import android.graphics.PointF;
import android.hardware.camera2.CameraCaptureSession;
import android.hardware.camera2.CameraCharacteristics;
import android.hardware.camera2.CameraDevice;
import android.hardware.camera2.CameraManager;
import android.hardware.camera2.CaptureRequest;
import android.hardware.camera2.params.StreamConfigurationMap;
import android.media.FaceDetector;
import android.media.Image;
import android.media.ImageReader;
import android.os.Handler;
import android.os.HandlerThread;
import android.os.SystemClock;
import android.util.Size;
import android.view.Surface;
import android.view.WindowManager;

import java.nio.ByteBuffer;
import java.util.Collections;
import java.util.Locale;

import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.UsedByGodot;

/**
 * AfterhoursFace (PHN-005, D-1209): head tracking for the avatar video call, on the phone only.
 * The front camera's frames are read here, a small grey copy goes to Android's built-in face finder, and only
 * numbers come out: getFace() → {"found": bool, "yaw": -1..1, "pitch": -1..1}. No picture is kept, saved or sent;
 * each frame is dropped as soon as it has been measured. The mouth still follows the voice and expressions are
 * tapped (game/audio/face_source.gd); this plugin only moves the head.
 * Conventions: yaw > 0 = the player turned to their own left, pitch > 0 = looking up. "Straight" is learned from
 * the first second of frames, so the player's natural pose is neutral.
 */
public class AfterhoursFace extends GodotPlugin {
    static final int ASK_CAMERA = 7312;
    static final long EVERY_MS = 120;          // about 8 measurements a second is plenty for a head turn
    static final int TARGET_W = 320;           // grey copy width: small, fast, enough for a face at arm's length
    static final int DARK = 35;                // mean brightness below this = too dark: neutral face

    private HandlerThread thread;
    private Handler handler;
    private CameraDevice device;
    private CameraCaptureSession session;
    private ImageReader reader;
    private int sensorRotation = 270;
    private boolean asked = false;
    private boolean wanted = false;
    private long lastMs = 0;
    private FaceDetector detector;
    private int detW = 0, detH = 0;
    private final FaceDetector.Face[] faces = new FaceDetector.Face[1];
    private float baseX = Float.NaN, baseY = Float.NaN;
    private int baseFrames = 0;
    private float yaw = 0f, pitch = 0f;
    private volatile String last = "{\"found\": false}";

    public AfterhoursFace(Godot godot) {
        super(godot);
    }

    @Override
    public String getPluginName() {
        return "AfterhoursFace";
    }

    /** Starts the front camera. Asks for camera permission the first time and returns false until it is given. */
    @UsedByGodot
    public boolean start() {
        Context c = getContext();
        if (c == null) return false;
        if (c.checkSelfPermission(Manifest.permission.CAMERA) != PackageManager.PERMISSION_GRANTED) {
            final Activity a = getActivity();
            if (!asked && a != null) {
                asked = true;
                runOnUiThread(() -> a.requestPermissions(new String[]{Manifest.permission.CAMERA}, ASK_CAMERA));
            }
            return false;
        }
        wanted = true;
        if (device != null) return true;
        return open(c);
    }

    /** The latest measurement as JSON (numbers only). */
    @UsedByGodot
    public String getFace() {
        return last;
    }

    @UsedByGodot
    public void stop() {
        wanted = false;
        close();
    }

    @Override
    public void onMainPause() {
        close();                               // never keep the camera while the game is in the background
    }

    @Override
    public void onMainResume() {
        Context c = getContext();
        if (wanted && device == null && c != null
                && c.checkSelfPermission(Manifest.permission.CAMERA) == PackageManager.PERMISSION_GRANTED) {
            open(c);
        }
    }

    @Override
    public void onMainDestroy() {
        stop();
    }

    private boolean open(Context c) {
        try {
            CameraManager cm = (CameraManager) c.getSystemService(Context.CAMERA_SERVICE);
            if (cm == null) return false;
            String front = null;
            CameraCharacteristics chars = null;
            for (String id : cm.getCameraIdList()) {
                CameraCharacteristics ch = cm.getCameraCharacteristics(id);
                Integer facing = ch.get(CameraCharacteristics.LENS_FACING);
                if (facing != null && facing == CameraCharacteristics.LENS_FACING_FRONT) {
                    front = id;
                    chars = ch;
                    break;
                }
            }
            if (front == null) return false;   // no front camera: the voice-driven face stays
            Integer so = chars.get(CameraCharacteristics.SENSOR_ORIENTATION);
            sensorRotation = so != null ? so : 270;
            StreamConfigurationMap map = chars.get(CameraCharacteristics.SCALER_STREAM_CONFIGURATION_MAP);
            Size size = smallest(map != null ? map.getOutputSizes(ImageFormat.YUV_420_888) : null);
            if (size == null) return false;
            thread = new HandlerThread("AfterhoursFace");
            thread.start();
            handler = new Handler(thread.getLooper());
            reader = ImageReader.newInstance(size.getWidth(), size.getHeight(), ImageFormat.YUV_420_888, 2);
            reader.setOnImageAvailableListener(this::onImage, handler);
            baseFrames = 0;
            baseX = baseY = Float.NaN;
            cm.openCamera(front, new CameraDevice.StateCallback() {
                @Override
                public void onOpened(CameraDevice d) {
                    device = d;
                    startSession();
                }

                @Override
                public void onDisconnected(CameraDevice d) {
                    d.close();
                    device = null;
                }

                @Override
                public void onError(CameraDevice d, int error) {
                    d.close();
                    device = null;
                    last = "{\"found\": false}";
                }
            }, handler);
            return true;
        } catch (SecurityException | IllegalArgumentException | IllegalStateException e) {
            close();
            return false;
        } catch (Exception e) {
            close();
            return false;
        }
    }

    @SuppressWarnings("deprecation")
    private void startSession() {
        try {
            final CameraDevice d = device;
            if (d == null || reader == null) return;
            d.createCaptureSession(Collections.singletonList(reader.getSurface()), new CameraCaptureSession.StateCallback() {
                @Override
                public void onConfigured(CameraCaptureSession s) {
                    session = s;
                    try {
                        CaptureRequest.Builder b = d.createCaptureRequest(CameraDevice.TEMPLATE_PREVIEW);
                        b.addTarget(reader.getSurface());
                        s.setRepeatingRequest(b.build(), null, handler);
                    } catch (Exception e) {
                        close();
                    }
                }

                @Override
                public void onConfigureFailed(CameraCaptureSession s) {
                    close();
                }
            }, handler);
        } catch (Exception e) {
            close();
        }
    }

    private void close() {
        try {
            if (session != null) session.close();
        } catch (Exception ignored) {
        }
        session = null;
        if (device != null) device.close();
        device = null;
        if (reader != null) reader.close();
        reader = null;
        if (thread != null) thread.quitSafely();
        thread = null;
        handler = null;
        last = "{\"found\": false}";
    }

    /** The smallest camera size that is still at least TARGET_W wide (less work, less battery). */
    private static Size smallest(Size[] sizes) {
        if (sizes == null || sizes.length == 0) return null;
        Size best = null;
        for (Size s : sizes) {
            int w = Math.max(s.getWidth(), s.getHeight());
            if (w < TARGET_W) continue;
            if (best == null || (long) s.getWidth() * s.getHeight() < (long) best.getWidth() * best.getHeight()) best = s;
        }
        return best != null ? best : sizes[0];
    }

    private void onImage(ImageReader r) {
        Image img = r.acquireLatestImage();
        if (img == null) return;
        try {
            long now = SystemClock.uptimeMillis();
            if (now - lastMs < EVERY_MS) return;
            lastMs = now;
            measure(img);
        } catch (Exception e) {
            last = "{\"found\": false}";
        } finally {
            img.close();                       // the picture is gone here; only the numbers below remain
        }
    }

    private int displayRotation() {
        try {
            Context c = getContext();
            WindowManager wm = (WindowManager) c.getSystemService(Context.WINDOW_SERVICE);
            switch (wm.getDefaultDisplay().getRotation()) {
                case Surface.ROTATION_90: return 90;
                case Surface.ROTATION_180: return 180;
                case Surface.ROTATION_270: return 270;
                default: return 0;
            }
        } catch (Exception e) {
            return 90;                         // the game is landscape
        }
    }

    private void measure(Image img) {
        Image.Plane y = img.getPlanes()[0];
        ByteBuffer buf = y.getBuffer();
        int rowStride = y.getRowStride(), pixStride = y.getPixelStride();
        int srcW = img.getWidth(), srcH = img.getHeight();
        int step = Math.max(1, Math.max(srcW, srcH) / TARGET_W);
        int w = srcW / step, h = srcH / step;
        // Front camera: turn the image upright for the face finder.
        int rot = (sensorRotation + displayRotation()) % 360;
        boolean swap = rot == 90 || rot == 270;
        int outW = (swap ? h : w) & ~1, outH = swap ? w : h;    // the face finder needs an even width
        int[] px = new int[outW * outH];
        long sum = 0;
        for (int j = 0; j < h; j++) {
            for (int i = 0; i < w; i++) {
                int v = buf.get(j * step * rowStride + i * step * pixStride) & 0xff;
                sum += v;
                int x, yy;
                switch (rot) {
                    case 90: x = h - 1 - j; yy = i; break;
                    case 180: x = w - 1 - i; yy = h - 1 - j; break;
                    case 270: x = j; yy = w - 1 - i; break;
                    default: x = i; yy = j;
                }
                if (x < outW && yy < outH) px[yy * outW + x] = 0xff000000 | (v << 16) | (v << 8) | v;
            }
        }
        if (sum / Math.max(1, (long) w * h) < DARK) {
            last = "{\"found\": false, \"dark\": true}";
            return;
        }
        Bitmap bmp = Bitmap.createBitmap(outW, outH, Bitmap.Config.RGB_565);
        bmp.setPixels(px, 0, outW, 0, 0, outW, outH);
        if (detector == null || detW != outW || detH != outH) {
            detector = new FaceDetector(outW, outH, 1);
            detW = outW;
            detH = outH;
        }
        int n = detector.findFaces(bmp, faces);
        bmp.recycle();
        if (n < 1 || faces[0] == null || faces[0].confidence() < 0.3f) {
            last = "{\"found\": false}";
            return;
        }
        PointF mid = new PointF();
        faces[0].getMidPoint(mid);
        float eyes = Math.max(4f, faces[0].eyesDistance());
        float fx = mid.x / eyes, fy = mid.y / eyes;   // in "eye distances", so near and far faces move alike
        if (baseFrames < 8) {                          // the first second: learn "straight"
            baseX = Float.isNaN(baseX) ? fx : baseX + (fx - baseX) / (baseFrames + 1);
            baseY = Float.isNaN(baseY) ? fy : baseY + (fy - baseY) / (baseFrames + 1);
            baseFrames++;
        }
        // Unmirrored camera: when the player turns to their own left, their face moves right in the picture.
        float ty = clamp((fx - baseX) / 1.2f), tp = clamp(-(fy - baseY) / 1.0f);
        yaw += (ty - yaw) * 0.5f;                      // smooth out the face finder's jitter
        pitch += (tp - pitch) * 0.5f;
        last = String.format(Locale.US, "{\"found\": true, \"yaw\": %.3f, \"pitch\": %.3f}", yaw, pitch);
    }

    private static float clamp(float v) {
        return Math.max(-1f, Math.min(1f, v));
    }
}
