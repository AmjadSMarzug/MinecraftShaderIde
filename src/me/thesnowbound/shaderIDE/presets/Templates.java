package me.thesnowbound.shaderIDE.presets;

public final class Templates {
    // the built-in presets, then the ones you made yourself
    public static java.util.List<Example> all() {
        java.util.List<Example> out = new java.util.ArrayList<>(EXAMPLES);
        out.addAll(UserPresets.load());
        return out;
    }

    public static final java.util.List<Example> EXAMPLES = java.util.List.of(
            new Example("black_hole_object", "Black Hole", "Object", "a real one floating in the item"),
            new Example("hogyoku_crystal", "Hogyoku", "Object", "faceted crystal with energy inside"),
            new Example("hollow_purple", "Hollow Purple", "Object", "red and blue collide into purple"),
            new Example("ringed_planet", "Ringed Planet", "Object", "gas giant with shadowed rings"),
            new Example("plasma_core", "Plasma Core", "Object", "lightning ball in spinning rings"),
            new Example("tesseract", "Tesseract", "Object", "a 4D cube turning through itself"),
            new Example("mandelbulb", "Mandelbulb", "Object", "a 3D fractal that slowly breathes"),
            new Example("gyroscope", "Gyroscope", "Object", "brass rings spinning in a gimbal"),
            new Example("liquid_metal", "Liquid Metal", "Object", "rippling chrome that sheds drops"),
            new Example("lava_lamp", "Lava Lamp", "Object", "wax blobs melting into each other"),
            new Example("mini_sun", "Mini Sun", "Object", "a boiling star with a corona"),
            new Example("portal", "Portal", "Surface", "a round swirling gateway"),
            new Example("rune_circle", "Rune Circle", "Surface", "a magic circle on the floor"),
            new Example("hologram_screen", "Hologram Screen", "Surface", "a floating panel of readouts"),
            new Example("force_field", "Force Field", "Surface", "a hex shield wall with hit ripples"),
            new Example("glitch_screen", "Glitch Screen", "Surface", "tearing, RGB split and noise"),
            new Example("lava_flow", "Lava Flow", "Material", "molten cracks under a dark crust"),
            new Example("star_cloth", "Star Cloth", "Material", "deep space seen through the item"),
            new Example("gold_shine", "Gold Shine", "Material", "solid gold with a sweeping glint"),
            new Example("cursed_flame", "Cursed Flame", "Material", "blocky blue fire burning upward"),
            new Example("rain_on_lens", "Rain on Lens", "Overlay", "drops beading and running down"),
            new Example("frost_edges", "Frost", "Overlay", "ice creeping in from the edges"),
            new Example("heartbeat", "Heartbeat", "Overlay", "red pulsing in on every beat"),
            new Example("domain_veil", "Domain Veil", "Overlay", "dark red air full of embers"),
            new Example("moonlit_ocean", "Moonlit Ocean", "Sky", "waves, moon and milky way"),
            new Example("astral_sigil", "Astral Sigil", "Sky", "a huge glowing sigil overhead"),
            new Example("event_horizon", "Event Horizon", "Sky", "black hole that bends light"),
            new Example("cosmic_rift", "Cosmic Rift", "Sky", "a tear with plasma pouring out"),
            new Example("hyperspace", "Hyperspace", "Sky", "stretched starlight"),
            new Example("nebula_core", "Nebula Core", "Object", "a glowing gas cloud hanging in the item"),
            new Example("ice_shard", "Ice Shard", "Object", "a faceted ice crystal turning in the item"),
            new Example("scanline_monitor", "Scanline Monitor", "Surface", "a green CRT screen with a rolling bar"),
            new Example("circuit_board", "Circuit Board", "Surface", "traces with light pulses running along them"),
            new Example("neon_grid", "Neon Grid", "Material", "the item covered in pulsing neon lines"),
            new Example("obsidian", "Obsidian", "Material", "polished black glass with a sliding sheen"),
            new Example("night_vision", "Night Vision", "Overlay", "a green visor with grain and a dark edge"),
            new Example("ember_drift", "Ember Drift", "Overlay", "red embers rising past the view"),
            new Example("aurora_sky", "Aurora Sky", "Sky", "stars and a rippling green and violet aurora"),
            new Example("sunset_sky", "Sunset Sky", "Sky", "a sinking sun over orange and purple clouds"),
            new Example("water_drop", "Water Drop", "Object", "a bead of water with a bright highlight"),
            new Example("galaxy_spiral", "Galaxy Spiral", "Object", "a spiral galaxy turning in the item"),
            new Example("brick_wall", "Brick Wall", "Surface", "warm light sweeping over old bricks"),
            new Example("rusted_plate", "Rusted Plate", "Surface", "riveted steel with rust creeping through"),
            new Example("rainbow_foil", "Rainbow Foil", "Material", "holographic colour that shifts with your angle"),
            new Example("frozen_ice", "Frozen Ice", "Material", "a frost coating with cracks running through"),
            new Example("vignette_pulse", "Vignette Pulse", "Overlay", "red alarm edges pulsing in and out"),
            new Example("rain_streaks", "Rain Streaks", "Overlay", "rain falling down the view"),
            new Example("storm_clouds", "Storm Clouds", "Sky", "dark clouds with lightning inside them"),
            new Example("synthwave_sky", "Synthwave", "Sky", "a striped neon sun and a grid running to the horizon"),
            new Example("web_sunset", "Web Sunset", "Sky", "the sunset from the website, with a dark sea below"),
            new Example("lantern", "Lantern", "Object", "a warm flame inside a frame of walls"),
            new Example("mushroom", "Mushroom", "Object", "a red cap with white spots on a pale stem"),
            new Example("dragon_egg", "Dragon Egg", "Object", "a speckled shell with glowing cracks"),
            new Example("lightning_orb", "Lightning Orb", "Object", "blue arcs crawling through a glowing sphere"),
            new Example("pyramid_relic", "Pyramid Relic", "Object", "a golden pyramid with a slow shine"),
            new Example("soap_bubble", "Soap Bubble", "Object", "a thin shell that shimmers in rainbow colours"),
            new Example("tornado", "Tornado", "Object", "a funnel of spinning dust"),
            new Example("ender_pearl", "Ender Pearl", "Object", "a teal sphere with drifting purple bands"),
            new Example("hazard_stripes", "Hazard Stripes", "Surface", "yellow and black stripes sliding along"),
            new Example("stone_tiles", "Stone Tiles", "Surface", "old floor tiles with dark grout"),
            new Example("hex_grid", "Hex Grid", "Surface", "a glowing honeycomb with a wave running through it"),
            new Example("ocean_panel", "Ocean Panel", "Surface", "rolling waves with foam on the crests"),
            new Example("matrix_rain", "Code Rain", "Surface", "green glyph columns falling at different speeds"),
            new Example("marble_slab", "Marble Slab", "Surface", "polished stone with gold veins"),
            new Example("neon_sign", "Neon Sign", "Surface", "a pink and blue tube sign that buzzes"),
            new Example("tv_static", "TV Static", "Surface", "grey static on a TV with no signal"),
            new Example("emerald", "Emerald", "Material", "deep green facets with a moving sparkle"),
            new Example("ghost", "Ghost", "Material", "pale and see-through with a drifting wave"),
            new Example("ember_veins", "Ember Veins", "Material", "dark rock with molten cracks"),
            new Example("cyber_circuit", "Cyber Circuit", "Material", "glowing traces with pulses running along them"),
            new Example("candy_gloss", "Candy Gloss", "Material", "bright swirled stripes with a wet shine"),
            new Example("dissolve_edge", "Dissolve", "Material", "grains that burn away with orange edges"),
            new Example("pastel_wave", "Pastel Wave", "Material", "soft pastel bands rolling across"),
            new Example("shadow_bloom", "Shadow Bloom", "Material", "violet shadow that glows where it's bright"),
            new Example("sepia_film", "Sepia Film", "Overlay", "an old film tint with grain and dark corners"),
            new Example("underwater", "Underwater", "Overlay", "blue water with rippling light caustics"),
            new Example("scanlines", "Scanlines", "Overlay", "fine lines with one rolling down the screen"),
            new Example("sandstorm", "Sandstorm", "Overlay", "tan grit blowing sideways across the view"),
            new Example("snowfall", "Snowfall", "Overlay", "soft flakes drifting down in three layers"),
            new Example("fire_border", "Fire Border", "Overlay", "flames licking in around the edges"),
            new Example("glitch_lines", "Glitch", "Overlay", "bands that jump sideways and flash"),
            new Example("lens_flare", "Lens Flare", "Overlay", "a sun glare with rings trailing off it"),
            new Example("milky_way", "Milky Way", "Sky", "a dusty band of stars arching overhead"),
            new Example("dawn_sky", "Dawn", "Sky", "a cool blue sky going pink and gold at the horizon"),
            new Example("fog_morning", "Foggy Morning", "Sky", "grey-blue haze with a pale hidden sun"),
            new Example("blood_moon", "Blood Moon", "Sky", "a huge red moon in a dark sky"),
            new Example("desert_dusk", "Desert Dusk", "Sky", "an orange sky over dark dune silhouettes"),
            new Example("polar_day", "Polar Day", "Sky", "a sun that never sets, circling the horizon"),
            new Example("ink_wash", "Ink Wash", "Sky", "rice paper with drifting clouds of ink"),
            new Example("web_sky_aqua", "Web Sky Aqua", "Sky", "a cyan web of light cells drifting past the stars"),
            new Example("web_sky_red", "Web Sky Red", "Sky", "a red web of light cells drifting past the stars"),
            new Example("web_sky_purple", "Web Sky Purple", "Sky", "a purple web of light cells drifting past the stars"),
            new Example("eclipse_sky", "Eclipse Sky", "Sky", "a dark moon crossing the sun's corona under violet"),
            new Example("fiery_sky", "Fiery Sky", "Sky", "flames rolling across the whole sky"),
            new Example("swirling_vignette_cyan", "Swirling Vignette Cyan", "Overlay", "cyan noise swirling in from the screen edges"),
            new Example("swirling_vignette_red", "Swirling Vignette Red", "Overlay", "red noise swirling in from the screen edges"),
            new Example("swirling_vignette_purple", "Swirling Vignette Purple", "Overlay", "purple noise swirling in from the screen edges"),
            new Example("orb_aqua", "Orb Aqua", "Object", "a glowing aqua orb with bright streaks of light"),
            new Example("orb_blue", "Orb Blue", "Object", "a glowing blue orb with bright streaks of light"),
            new Example("orb_green", "Orb Green", "Object", "a glowing green orb with bright streaks of light"),
            new Example("orb_grey", "Orb Grey", "Object", "a glowing grey orb with bright streaks of light"),
            new Example("orb_orange", "Orb Orange", "Object", "a glowing orange orb with bright streaks of light"),
            new Example("orb_purple", "Orb Purple", "Object", "a glowing purple orb with bright streaks of light"),
            new Example("orb_red", "Orb Red", "Object", "a glowing red orb with bright streaks of light"),
            new Example("orb_yellow", "Orb Yellow", "Object", "a glowing yellow orb with bright streaks of light"),
            new Example("text_neon", "Neon Text", "Text", "letters that glow and pulse"),
            new Example("text_toxic", "Toxic Text", "Text", "green letters with bubbles that pop"),
            new Example("text_glitch", "Glitch Text", "Text", "bands of letters jumping sideways"),
            new Example("text_rainbow", "Rainbow Text", "Text", "a rainbow flowing through the word"),
            new Example("text_fire", "Fire Text", "Text", "hot letters that flicker upward"),
            new Example("text_digital_rain", "Digital Rain Text", "Text", "green streaks falling down each letter"),
            new Example("text_frost", "Frost Text", "Text", "icy letters with moving sparkles"),
            new Example("text_electric", "Electric Text", "Text", "arcs of white-hot light crackle across the letters"),
            new Example("text_party", "Party Text", "Text", "letters that cycle through a bright party palette"),
            new Example("text_ghost", "Ghost Text", "Text", "pale letters that fade in and out"),
            new Example("text_jelly", "Jelly Text", "Text", "wobbly, see-through pink letters"),
            new Example("text_candy", "Candy Text", "Text", "striped, glossy candy letters"),
            new Example("text_spin", "Spin Text", "Text", "colours that spin around each letter"),
            new Example("text_sunset", "Sunset Text", "Text", "letters coloured like a sunset, top to bottom"),
            new Example("text_starlight", "Starlight Text", "Text", "letters with twinkling stars inside"),
            new Example("text_water", "Water Text", "Text", "rippling blue letters with light caustics"),
            new Example("text_shake", "Shake Text", "Text", "letters that shiver with a fast tremble"),
            new Example("text_bobbing", "Bobbing Letters", "Text", "each letter bobs up and down in turn"),
            new Example("text_flag", "Flag Text", "Text", "letters that ripple like a flag in the wind"),
            new Example("text_frostbite", "Frostbite Text", "Text", "frost creeps in from the edges"),
            new Example("text_dissolve", "Dissolve Text", "Text", "letters that break into grains and fade"),
            new Example("text_decrypting", "Decrypting Text", "Text", "letters that flicker and then settle"),
            new Example("text_slime", "Slime Text", "Text", "green slime letters that wobble and bulge"),
            new Example("text_coin_flip", "Coin Flip Text", "Text", "letters that spin like a flipping coin"),
            new Example("text_bloody", "Bloody Tremble", "Text", "dripping red letters that shake with fear"),
            new Example("text_witch_magic", "Witch Magic", "Text", "purple letters with a sparkle orbiting them"),
            new Example("text_nether_portal", "Nether Portal Text", "Text", "purple letters swirling like a portal"),
            new Example("text_typewriter", "Typewriter Text", "Text", "letters that type in one at a time"),
            new Example("text_legendary", "Legendary Text", "Text", "gold letters with a shine sweeping across"),
            new Example("text_hop", "Hop Text", "Text", "letters that hop one after another in a wave"),
            new Example("text_sticker", "Sticker Text", "Text", "letters with a white sticker outline"),
            new Example("text_enchanted", "Enchanted Text", "Text", "purple runes swirling around the letters, with a glint"),
            new Example("bliss_cloud_drift", "Cloud Drift", "Sky", "warped clouds drifting over a dusk gradient"),
            new Example("bliss_repeating_blobs", "Repeating Blobs", "Sky", "raymarched blobs repeating through the sky, lit from above"),
            new Example("bliss_plasma_orb", "Plasma Orb", "Object", "a pulsing plasma sphere with a gold glow"),
            new Example("text_slime_drip", "Slime Drip Text", "Text", "green slime dripping down each letter"),
            new Example("web_beat", "Web Beat", "Sky", "a cell web that fades in, holds, and fades out in a steady beat"),
            new Example("web_sky_bulk", "Web Sky 32 Colours", "Sky", "32 colours in one effect. BulkEffect Example"),
            new Example("vignette_bulk", "Swirl Vignette 32 Colours", "Overlay", "32 colours in one effect. BulkEffect Example"),
            new Example("shockwave_sky", "Shockwave", "Sky", "a ring of pushed space rolls out and bends the stars"),
            new Example("beam_object", "Beam", "Object", "a glowing column of light rising through the item"),
            new Example("laser_object", "Laser", "Object", "a thin red laser that wobbles and flickers"),
            new Example("trail_particle_object", "Trail Particle", "Object", "a spark that loops through the item and leaves a fading trail"),
            new Example("dream_pastel", "Dream Pastel", "Sky", "peach and lilac with puffy clouds"));

    public static final String NEW_SURFACE = """
            // the line below picks the item's shape: cube, panel, pillar or floor
            #pragma vessel shape panel

            // uv runs from 0 to 1 across each face of the item, pos is the same point in the item's -1 to 1 box,
            // normal points out of the face and view is the direction you're looking. return alpha 0 to cut holes
            vec4 surface(vec2 uv, vec3 pos, vec3 normal, vec3 view, float time) {
                vec2 grid = abs(fract(uv * 4.0) - 0.5);
                float line = 1.0 - smoothstep(0.42, 0.5, max(grid.x, grid.y));
                vec3 color = mix(vec3(0.05, 0.08, 0.12), vec3(0.4, 0.8, 1.0), line);
                color *= 0.8 + 0.2 * sin(time * 2.0 + uv.y * 10.0);
                return vec4(color, 1.0);
            }
            """;

    public static final String PREVIEW_SURFACE_TAIL = """

            vec2 previewBox(vec3 ro, vec3 rd) {
                vec3 inv = 1.0 / rd;
                vec3 a = (-1.0 - ro) * inv;
                vec3 b = (1.0 - ro) * inv;
                vec3 lo = min(a, b);
                vec3 hi = max(a, b);
                return vec2(max(max(lo.x, lo.y), lo.z), min(min(hi.x, hi.y), hi.z));
            }

            void main() {
                float f = 1.0 / tan(radians(35.0));
                vec3 rd = normalize(uView * vec3(screen.x * uAspect, screen.y, -f));
                vec3 ro = uView * vec3(0.0, 0.0, 3.0);
                vec3 back = mix(vec3(0.05), vec3(0.11), screen.y * 0.5 + 0.5);
                vec2 hit = previewBox(ro / SHAPE_SIZE, rd / SHAPE_SIZE);
                if (hit.x < hit.y && hit.y > 0.0) {
                    vec3 p = (ro + rd * max(hit.x, 0.0)) / SHAPE_SIZE;
                    vec3 a = abs(p);
                    // the game only gives flat shapes their two big faces, so the preview skips the thin edges too
                    bool edge = (SHAPE_SIZE.z < 0.1 && a.z < 0.999) || (SHAPE_SIZE.y < 0.1 && a.y < 0.999);
                    vec3 n;
                    vec2 uv;
                    if (a.x >= a.y && a.x >= a.z) { n = vec3(sign(p.x), 0.0, 0.0); uv = p.zy; }
                    else if (a.y >= a.z) { n = vec3(0.0, sign(p.y), 0.0); uv = p.xz; }
                    else { n = vec3(0.0, 0.0, sign(p.z)); uv = p.xy; }
                    vec4 o = edge ? vec4(0.0) : surface(uv * 0.5 + 0.5, p, n, rd, uTime);
                    back = mix(back, clamp(o.rgb, 0.0, 1.0), clamp(o.a, 0.0, 1.0));
                }
                outColor = vec4(back, 1.0);
            }
            """;

    public static final String NEW_MATERIAL = """
            // texel is the item's own pixel colour, uv goes 0 to 1 across the sprite, normal faces out of the item
            // and view is the direction you're looking. every pixel you can see on the item runs through this
            vec4 material(vec4 texel, vec2 uv, vec3 normal, vec3 view, float time) {
                float wave = 0.5 + 0.5 * sin(uv.x * 12.0 + uv.y * 6.0 - time * 3.0);
                vec3 color = texel.rgb * mix(vec3(0.2, 0.4, 1.0), vec3(0.7, 1.0, 1.0), wave);
                return vec4(color, 1.0);
            }
            """;

    public static final String NEW_OVERLAY = """
            // screen goes from 0,0 in the bottom left corner to 1,1 in the top right, dir is where you're looking.
            // whatever you return is laid over the player's view, so keep alpha low where they still need to see
            vec4 overlay(vec2 screen, vec3 dir, float time) {
                float edge = length(screen - 0.5) * 1.4;
                float pulse = 0.85 + 0.15 * sin(time * 2.0);
                return vec4(0.25, 0.0, 0.05, smoothstep(0.45, 1.0, edge) * pulse);
            }
            """;

    public static final String PREVIEW_MATERIAL_TAIL = """

            void main() {
                float f = 1.0 / tan(radians(35.0));
                vec3 rd = normalize(uView * vec3(screen.x * uAspect, screen.y, -f));
                vec3 ro = uView * vec3(0.0, 0.0, 1.9);
                vec3 back = mix(vec3(0.05), vec3(0.11), screen.y * 0.5 + 0.5);
                float t = -ro.z / rd.z;
                vec2 p = (ro + rd * t).xy;
                // the same gem the build uses when there's no png of your own, so you see it on real pixels
                vec2 pixel = floor((vec2(p.x, -p.y) * 0.5 + 0.5) * 16.0);
                if (t > 0.0 && abs(p.x) < 1.0 && abs(p.y) < 1.0 && abs(pixel.x - 7.5) + abs(pixel.y - 7.5) <= 7.5) {
                    vec3 shade = vec3(150.0 + (15.0 - pixel.y) * 6.0) / 255.0;
                    vec3 n = vec3(0.0, 0.0, rd.z < 0.0 ? 1.0 : -1.0);
                    vec4 o = material(vec4(shade, 1.0), vec2(p.x, -p.y) * 0.5 + 0.5, n, rd, uTime);
                    back = mix(back, clamp(o.rgb, 0.0, 1.0), clamp(o.a, 0.0, 1.0));
                }
                outColor = vec4(back, 1.0);
            }
            """;

    public static final String PREVIEW_OVERLAY_TAIL = """

            void main() {
                float f = 1.0 / tan(radians(35.0));
                vec3 dir = normalize(uView * vec3(screen.x * uAspect, screen.y, -f));
                // a stand in world with a horizon and a grid floor, just so the overlay has something to sit on
                vec3 world = mix(vec3(0.45, 0.6, 0.8), vec3(0.15, 0.3, 0.6), clamp(dir.y * 2.0, 0.0, 1.0));
                if (dir.y < 0.0) {
                    vec2 floorAt = dir.xz / -dir.y * 1.6;
                    vec2 cell = abs(fract(floorAt) - 0.5);
                    world = mix(vec3(0.2, 0.32, 0.18), vec3(0.28, 0.42, 0.24), step(0.47, max(cell.x, cell.y)));
                    world = mix(world, vec3(0.45, 0.6, 0.8), exp(dir.y * 12.0));
                }
                vec4 o = overlay(screen * 0.5 + 0.5, dir, uTime);
                outColor = vec4(mix(world, clamp(o.rgb, 0.0, 1.0), clamp(o.a, 0.0, 1.0)), 1.0);
            }
            """;

    public static final String NEW_OBJECT = """
            // origin is where the ray enters the item's box (-1 to 1 on every axis), dir is the ray direction.
            // return alpha 0 wherever there's nothing, so the world shows through
            vec4 object(vec3 origin, vec3 dir, float time) {
                float t = 0.0;
                for (int i = 0; i < 64; i++) {
                    vec3 p = origin + dir * t;
                    float d = length(p) - (0.5 + 0.05 * sin(time * 2.0));
                    if (d < 0.001) {
                        vec3 n = normalize(p);
                        float light = max(dot(n, normalize(vec3(0.5, 0.8, 0.3))), 0.0);
                        return vec4(vec3(0.3, 0.6, 1.0) * (0.2 + light), 1.0);
                    }
                    t += d;
                    if (t > 3.5) break;
                }
                return vec4(0.0);
            }
            """;

    public static final String NEW_EFFECT = """
            float hash(vec3 p) {
                return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
            }

            float noise(vec3 p) {
                vec3 i = floor(p);
                vec3 f = fract(p);
                f = f * f * (3.0 - 2.0 * f);
                return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x),
                               mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
                           mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x),
                               mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
            }

            // dir is where the player is looking, time is in seconds
            vec3 sky(vec3 dir, float time) {
                float n = noise(dir * 4.0 + time * 0.2);
                vec3 low = vec3(0.05, 0.02, 0.12);
                vec3 high = vec3(0.45, 0.25, 0.85);
                return mix(low, high, n * (0.6 + 0.4 * dir.y));
            }
            """;

    public static final String PREVIEW_VERTEX = """
            #version 330
            out vec2 screen;
            void main() {
                vec2 p = vec2((gl_VertexID << 1) & 2, gl_VertexID & 2);
                screen = p * 2.0 - 1.0;
                gl_Position = vec4(screen, 0.0, 1.0);
            }
            """;

    public static final String PREVIEW_HEAD = """
            #version 330
            in vec2 screen;
            out vec4 outColor;
            uniform float uTime;
            uniform float uAspect;
            uniform mat3 uView;
            float intro = 1.0;
            """;

    public static final String PREVIEW_TAIL = """

            void main() {
                float f = 1.0 / tan(radians(35.0));
                vec3 dir = normalize(uView * vec3(screen.x * uAspect, screen.y, -f));
                // replays the intro every 15 seconds so you can watch it without going in game
                intro = clamp(mod(uTime, 15.0) / 5.0, 0.0, 1.0);
                outColor = vec4(clamp(sky(dir, uTime), 0.0, 1.0), 1.0);
            }
            """;

    public static final String PREVIEW_OBJECT_TAIL = """

            vec2 previewBox(vec3 ro, vec3 rd) {
                vec3 inv = 1.0 / rd;
                vec3 a = (-1.0 - ro) * inv;
                vec3 b = (1.0 - ro) * inv;
                vec3 lo = min(a, b);
                vec3 hi = max(a, b);
                return vec2(max(max(lo.x, lo.y), lo.z), min(min(hi.x, hi.y), hi.z));
            }

            void main() {
                float f = 1.0 / tan(radians(35.0));
                vec3 rd = normalize(uView * vec3(screen.x * uAspect, screen.y, -f));
                vec3 ro = uView * vec3(0.0, 0.0, 2.5);
                vec3 back = mix(vec3(0.05), vec3(0.11), screen.y * 0.5 + 0.5);
                vec2 hit = previewBox(ro, rd);
                if (hit.x < hit.y && hit.y > 0.0) {
                    vec4 o = object(ro + rd * max(hit.x, 0.0), rd, uTime);
                    back = mix(back, clamp(o.rgb, 0.0, 1.0), clamp(o.a, 0.0, 1.0));
                }
                outColor = vec4(back, 1.0);
            }
            """;

    public static int headLines(String defines) {
        return (int) (PREVIEW_HEAD + defines).chars().filter(c -> c == '\n').count();
    }

    private Templates() {
    }
}
