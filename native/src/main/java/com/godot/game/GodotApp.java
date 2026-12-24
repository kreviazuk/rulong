package com.godot.game;

import org.godotengine.godot.Godot;
import org.godotengine.godot.GodotActivity;
import org.godotengine.godot.plugin.GodotPlugin;
import java.util.Collections;
import java.util.Set;

public final class GodotApp extends GodotActivity {
    @Override public Set<GodotPlugin> getHostPlugins(Godot engine) {
        return Collections.singleton(new MapleVoice(engine));
    }
}
