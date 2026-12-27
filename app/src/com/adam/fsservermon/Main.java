package com.adam.fsservermon;

import android.app.Activity;
import android.content.SharedPreferences;
import android.graphics.Color;
import android.os.Bundle;
import android.os.Handler;
import android.text.InputType;
import android.view.Gravity;
import android.view.View;
import android.widget.Button;
import android.widget.EditText;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;
import java.net.HttpURLConnection;
import java.net.URI;


/** One screen: status, settings and shutdown. Talks to agent.py over HTTP. */
public class Main extends Activity
{
    private final Handler ui = new Handler();
    private SharedPreferences prefs;
    private EditText host, port, token;
    private TextView status, message;

    private final Runnable poll = new Runnable()
    {
        public void run()
        {
            request("GET", "/status");
            ui.postDelayed(this, 5000);
        }
    };

    @Override
    protected void onCreate(Bundle state)
    {
        super.onCreate(state);

        prefs = getSharedPreferences("settings", MODE_PRIVATE);
        LinearLayout root = new LinearLayout(this);
        root.setOrientation(LinearLayout.VERTICAL);
        root.setPadding(96, 48, 96, 48);

        status = text(root, 32);
        host = field(root, "Server IP or hostname", "host", "");
        port = field(root, "Port", "port", "8765");
        token = field(root, "Token (printed by install.sh)", "token", "");

        final Button btnSaveSettings = button(root, "SAVE SETTINGS", new View.OnClickListener()
        {
            public void onClick(View v)
            {
                prefs.edit()
                    .putString("host", value(host))
                    .putString("port", value(port))
                    .putString("token", value(token))
                    .apply();

                message.setText("Saved");
                ui.removeCallbacks(poll);
                poll.run();
            }
        });
        final Button btnShutdown = button(root, "SHUT DOWN SERVER", new View.OnClickListener()
        {
            public void onClick(View v)
            {
                message.setText("Sending shutdown...");
                request("POST", "/shutdown");
            }
        });

        message = text(root, 18);

        ScrollView scroll = new ScrollView(this);
        scroll.addView(root);
        setContentView(scroll);

        // Default-focus on the save-settings button.
        btnSaveSettings.requestFocus();

        // NOTE(Adam): We could default-focus on this button, but this will lead to
        // loads of accidental server shutdowns that may arise from double-presses, etc...
        // btnShutdown.requestFocus();
    }

    @Override
    protected void onResume()
    {
        super.onResume();
        poll.run();
    }

    @Override
    protected void onPause()
    {
        super.onPause();
        ui.removeCallbacks(poll);
    }

    /** Runs one HTTP call off the UI thread, using the saved settings. */
    private void request(final String method, final String path)
    {
        final String h = prefs.getString("host", "");
        final String p = prefs.getString("port", "8765");
        final String t = prefs.getString("token", "");

        if (h.isEmpty())
        {
            show("Not configured", Color.GRAY);
            return;
        }

        new Thread()
        {
            @Override
            public void run()
            {
                int code = -1; // Stays -1 if unreachable
                try
                {
                    URI uri = new URI("http", null, h, Integer.parseInt(p), path, null, null);
                    HttpURLConnection c = (HttpURLConnection)uri.toURL().openConnection();
                    c.setRequestMethod(method);
                    c.setConnectTimeout(3000);
                    c.setReadTimeout(3000);
                    c.setRequestProperty("X-Token", t);
                    code = c.getResponseCode();
                    c.disconnect();
                }
                catch (Exception e)
                {
                    android.util.Log.w("FsServerMon", e.toString());
                }

                final int result = code;
                ui.post(new Runnable() { public void run() { handle(method, result); } });
            }
        }.start();
    }

    private void handle(final String method, int code)
    {
        if (code == 200)
            show("Server ONLINE", Color.rgb(34, 197, 94));
        else if (code == 401)
            show("Online, but wrong token", Color.rgb(245, 158, 11));
        else if (code == -1)
            show("Server OFFLINE", Color.rgb(239, 68, 68));
        else
            show("Unexpected reply: " + code, Color.GRAY);

        if (method.equals("POST"))
            message.setText((code == 200) ? "Shutdown accepted" : "Shutdown failed");
    }

    private void show(final String s, int color)
    {
        status.setText("\u25CF " + s);
        status.setTextColor(color);
    }

    private static String value(final EditText e)
    {
        return e.getText().toString().trim();
    }

    private TextView text(LinearLayout root, int size)
    {
        TextView v = new TextView(this);
        v.setTextSize(size);
        v.setGravity(Gravity.CENTER);
        root.addView(v);

        return v;
    }

    private EditText field(LinearLayout root, final String hint, final String key, final String def)
    {
        EditText e = new EditText(this);
        e.setHint(hint);
        e.setSingleLine();
        e.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_VARIATION_VISIBLE_PASSWORD);
        e.setText(prefs.getString(key, def));
        root.addView(e, -1, -2);

        return e;
    }

    private Button button(LinearLayout root, final String label, View.OnClickListener l)
    {
        Button b = new Button(this);
        b.setText(label);
        b.setOnClickListener(l);
        root.addView(b, -1, -2);

        return b;
    }
}
