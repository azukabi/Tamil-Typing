// Tamil for Android: a web view around the shared offline page (assets/web).
package com.amarlab.tamiltranslator;

import android.Manifest;
import android.app.Activity;
import android.content.ActivityNotFoundException;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.net.Uri;
import android.os.Bundle;
import android.webkit.*;
import java.io.IOException;
import java.util.Collections;

public class MainActivity extends Activity {
    // A made-up https address answered from the app's own files: the page needs a secure origin for the microphone.
    private static final String HOST = "appassets.androidplatform.net";
    private WebView web;
    private PermissionRequest waiting;
    private ValueCallback<Uri[]> chooser;

    @Override protected void onCreate(Bundle b) {
        super.onCreate(b);
        web = new WebView(this);
        web.getSettings().setJavaScriptEnabled(true);
        web.getSettings().setDomStorageEnabled(true);
        web.getSettings().setAllowFileAccess(false);
        web.getSettings().setMediaPlaybackRequiresUserGesture(false);
        web.setWebViewClient(new WebViewClient() {
            @Override public WebResourceResponse shouldInterceptRequest(WebView v, WebResourceRequest r) { return serve(r.getUrl()); }
            @Override public boolean shouldOverrideUrlLoading(WebView v, WebResourceRequest r) { return !HOST.equals(r.getUrl().getHost()); }
            @Override public boolean onRenderProcessGone(WebView v, RenderProcessGoneDetail d) { recreate(); return true; }
        });
        web.setWebChromeClient(new WebChromeClient() {
            @Override public void onPermissionRequest(PermissionRequest r) {
                boolean mic = HOST.equals(r.getOrigin().getHost()) && r.getResources().length == 1
                    && PermissionRequest.RESOURCE_AUDIO_CAPTURE.equals(r.getResources()[0]);
                if (!mic) r.deny();
                else if (checkSelfPermission(Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED) r.grant(r.getResources());
                else { waiting = r; requestPermissions(new String[]{Manifest.permission.RECORD_AUDIO}, 1); }
            }
            @Override public boolean onShowFileChooser(WebView v, ValueCallback<Uri[]> cb, FileChooserParams p) {
                if (chooser != null) chooser.onReceiveValue(null);
                chooser = cb;
                Intent i = new Intent(Intent.ACTION_GET_CONTENT).addCategory(Intent.CATEGORY_OPENABLE).setType("*/*")
                    .putExtra(Intent.EXTRA_MIME_TYPES, new String[]{"audio/*", "video/mp4", "application/ogg"});
                try { startActivityForResult(i, 2); } catch (ActivityNotFoundException e) { chooser = null; return false; }
                return true;
            }
        });
        setContentView(web);
        web.loadUrl("https://" + HOST + "/index.html");
    }
    private WebResourceResponse serve(Uri u) {
        WebResourceResponse none = new WebResourceResponse("text/plain", "utf-8", 404, "Not Found", Collections.emptyMap(), new java.io.ByteArrayInputStream(new byte[0]));
        if (!HOST.equals(u.getHost()) || u.getPath() == null) return none;
        String p = u.getPath(), type = p.endsWith(".html") ? "text/html" : p.endsWith(".js") || p.endsWith(".mjs") ? "text/javascript"
            : p.endsWith(".json") ? "application/json" : p.endsWith(".wasm") ? "application/wasm" : p.endsWith(".png") ? "image/png" : "application/octet-stream";
        try { return new WebResourceResponse(type, type.startsWith("text") || type.endsWith("json") ? "utf-8" : null, getAssets().open("web" + p)); }
        catch (IOException e) { return none; }
    }
    @Override public void onRequestPermissionsResult(int code, String[] p, int[] res) {
        if (code != 1 || waiting == null) return;
        if (res.length > 0 && res[0] == PackageManager.PERMISSION_GRANTED) waiting.grant(waiting.getResources()); else waiting.deny();
        waiting = null;
    }
    @Override protected void onActivityResult(int code, int result, Intent data) {
        if (code != 2 || chooser == null) return;
        chooser.onReceiveValue(result == RESULT_OK && data != null && data.getData() != null ? new Uri[]{data.getData()} : null);
        chooser = null;
    }
    @Override protected void onDestroy() { web.destroy(); super.onDestroy(); }
}
