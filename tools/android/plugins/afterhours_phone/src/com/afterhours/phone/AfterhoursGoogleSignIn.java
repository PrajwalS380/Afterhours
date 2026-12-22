package com.afterhours.phone;

import android.app.Activity;
import android.os.CancellationSignal;

import androidx.credentials.Credential;
import androidx.credentials.CredentialManager;
import androidx.credentials.CredentialManagerCallback;
import androidx.credentials.CustomCredential;
import androidx.credentials.GetCredentialRequest;
import androidx.credentials.GetCredentialResponse;
import androidx.credentials.exceptions.GetCredentialCancellationException;
import androidx.credentials.exceptions.GetCredentialException;
import androidx.credentials.exceptions.NoCredentialException;

import com.google.android.libraries.identity.googleid.GetSignInWithGoogleOption;
import com.google.android.libraries.identity.googleid.GoogleIdTokenCredential;

import java.util.HashSet;
import java.util.Set;
import java.util.concurrent.Executor;
import java.util.concurrent.Executors;

import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.SignalInfo;
import org.godotengine.godot.plugin.UsedByGodot;

/**
 * AfterhoursGoogleSignIn (ACC-002, D-1179, D-1277): "Sign in with Google" through Android Credential Manager.
 * Contract (docs/ops/google-signin.md, game/net/google_sign_in.gd):
 *   signIn(webClientId) → emits sign_in_done(idToken, error) exactly once.
 *   Success: the Google ID token and an empty error. Cancelled: both empty. Failure: an empty token and an error
 *   code ("unavailable", "busy", "no_account", "failed") that the game turns into translated text.
 * The token goes straight to our server, which checks it with Google. Nothing from the Google account (email, name,
 * photo) is kept by this plugin or the game. No extra Android permissions.
 */
public class AfterhoursGoogleSignIn extends GodotPlugin {
    static final String DONE = "sign_in_done";

    private final Executor worker = Executors.newSingleThreadExecutor();
    private boolean busy = false;

    public AfterhoursGoogleSignIn(Godot godot) {
        super(godot);
    }

    @Override
    public String getPluginName() {
        return "AfterhoursGoogleSignIn";
    }

    @Override
    public Set<SignalInfo> getPluginSignals() {
        Set<SignalInfo> s = new HashSet<>();
        s.add(new SignalInfo(DONE, String.class, String.class));
        return s;
    }

    /** Version of this plugin's method list, so the game can tell an old plugin from a new one. */
    @UsedByGodot
    public int version() {
        return 1;
    }

    /** Shows Google's account sheet. Always answers with exactly one sign_in_done. */
    @UsedByGodot
    public void signIn(String webClientId) {
        final Activity a = getActivity();
        if (a == null || webClientId == null || webClientId.isEmpty()) {
            finish("", "unavailable");
            return;
        }
        synchronized (this) {
            if (busy) {
                // The game waits for one answer per call: answer this one at once, the first keeps going.
                emitSignal(DONE, "", "busy");
                return;
            }
            busy = true;
        }
        GetSignInWithGoogleOption option = new GetSignInWithGoogleOption.Builder(webClientId).build();
        final GetCredentialRequest request = new GetCredentialRequest.Builder().addCredentialOption(option).build();
        runOnUiThread(() -> {
            try {
                CredentialManager.create(a).getCredentialAsync(a, request, new CancellationSignal(), worker,
                        new CredentialManagerCallback<GetCredentialResponse, GetCredentialException>() {
                            @Override
                            public void onResult(GetCredentialResponse response) {
                                handle(response.getCredential());
                            }

                            @Override
                            public void onError(GetCredentialException e) {
                                if (e instanceof GetCredentialCancellationException) {
                                    finish("", "");
                                } else if (e instanceof NoCredentialException) {
                                    finish("", "no_account");
                                } else {
                                    finish("", "failed");
                                }
                            }
                        });
            } catch (RuntimeException e) {
                finish("", "unavailable");
            }
        });
    }

    private void handle(Credential c) {
        if (c instanceof CustomCredential
                && GoogleIdTokenCredential.TYPE_GOOGLE_ID_TOKEN_CREDENTIAL.equals(c.getType())) {
            try {
                String token = GoogleIdTokenCredential.createFrom(c.getData()).getIdToken();
                finish(token == null ? "" : token, token == null ? "failed" : "");
                return;
            } catch (RuntimeException e) {
                // falls through to the generic message
            }
        }
        finish("", "failed");
    }

    private void finish(String token, String error) {
        synchronized (this) {
            busy = false;
        }
        emitSignal(DONE, token, error);
    }
}
