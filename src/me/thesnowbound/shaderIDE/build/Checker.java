package me.thesnowbound.shaderIDE.build;

import me.thesnowbound.shaderIDE.library.Library;
import me.thesnowbound.shaderIDE.project.Project;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.LinkedHashMap;
import java.util.Map;
import java.util.regex.Pattern;

// the same compile check the build runs, for one effect at a time, with a kind for every entry function the IDE knows.
// the build, the command line test and the MCP server all use this, so they agree on what compiles
public final class Checker {
    private Checker() {
    }

    static final Pattern TEXT = Pattern.compile("(?m)^\\s*vec4\\s+text\\s*\\(");
    static final Pattern OBJECT = Pattern.compile("(?m)^\\s*vec4\\s+object\\s*\\(");
    static final Pattern OVERLAY = Pattern.compile("(?m)^\\s*vec4\\s+overlay\\s*\\(");
    static final Pattern SURFACE = Pattern.compile("(?m)^\\s*vec4\\s+surface\\s*\\(");
    static final Pattern MATERIAL = Pattern.compile("(?m)^\\s*vec4\\s+material\\s*\\(");
    static final Pattern SKY = Pattern.compile("(?m)^\\s*vec3\\s+sky\\s*\\(");

    public static String kind(String src) {
        if (TEXT.matcher(src).find()) return "text";
        if (OBJECT.matcher(src).find()) return "object";
        if (OVERLAY.matcher(src).find()) return "overlay";
        if (SURFACE.matcher(src).find()) return "surface";
        if (MATERIAL.matcher(src).find()) return "material";
        if (SKY.matcher(src).find()) return "sky";
        return "unknown";
    }

    static final Map<String, String> CALLS = new LinkedHashMap<>();
    static {
        CALLS.put("sky", "fragColor = vec4(sky(vec3(0.3, 0.4, 1.0), 1.0), 1.0);");
        CALLS.put("object", "fragColor = object(vec3(0.0), vec3(0.0, 0.0, 1.0), 1.0);");
        CALLS.put("overlay", "fragColor = overlay(vec2(0.5), vec3(0.0, 0.0, 1.0), 1.0);");
        CALLS.put("surface", "fragColor = surface(vec2(0.5), vec3(0.0), vec3(0.0, 0.0, 1.0), vec3(0.0, 0.0, 1.0), 1.0);");
        CALLS.put("material", "fragColor = material(vec4(1.0), vec2(0.5), vec3(0.0, 0.0, 1.0), vec3(0.0, 0.0, 1.0), 1.0);");
        CALLS.put("text", "fragColor = text(vec2(1.0), vec2(8.0), 1.0);");
    }

    // the compiler's errors for this source, or "" when it compiles. defines are the effect's own #defines
    public static String check(String src, Map<String, String> defines) throws IOException {
        String kind = kind(src);
        if (kind.equals("unknown")) {
            return "no entry function found. A sky needs vec3 sky(vec3 dir, float time), an object needs vec4 object(vec3 origin, vec3 dir, float time), "
                    + "a text effect needs vec4 text(vec2 p, vec2 size, float time)";
        }
        StringBuilder head = new StringBuilder("#version 330\n");
        defines.forEach((k, v) -> head.append("#define ").append(k).append(' ').append(v).append('\n'));
        String wrapped = head + Library.expand(src) + "\nout vec4 fragColor;\nvoid main() { " + CALLS.get(kind) + " }\n";
        Path glslang = Forge.glslang();
        if (glslang == null) return "glslang isn't installed, so the effect can't be checked";
        Path tmp = Files.createTempFile("shader-ide-check", ".frag");
        try {
            Files.writeString(tmp, wrapped, StandardCharsets.UTF_8);
            Process p = new ProcessBuilder(glslang.toString(), "-S", "frag", tmp.toString()).redirectErrorStream(true).start();
            String output = new String(p.getInputStream().readAllBytes(), StandardCharsets.UTF_8);
            try {
                p.waitFor();
            } catch (InterruptedException e) {
                Thread.currentThread().interrupt();
                return "interrupted";
            }
            StringBuilder errors = new StringBuilder();
            for (String line : output.split("\\R")) if (line.contains("ERROR")) errors.append(line).append('\n');
            return errors.toString().strip();
        } finally {
            Files.deleteIfExists(tmp);
        }
    }

    // a project's effect, checked the way the build sees it
    public static String check(Project project, Project.Effect effect) throws IOException {
        return check(Files.readString(project.dir.resolve(effect.file())), effect.defines());
    }
}
