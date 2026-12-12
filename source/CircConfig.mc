import Toybox.Application;
import Toybox.Application.Properties;
import Toybox.Application.Storage;
import Toybox.Lang;

module CircConfig {

    // Palette indices inside each theme row
    const P_PRIMARY   = 0;
    const P_SECONDARY = 1;
    const P_ACCENT    = 2;
    const P_BADGE     = 3;
    const P_SUB       = 4;
    const P_DIM       = 5;

    // 10 AMOLED colorways
    const THEME_NAMES as Array<String> = [
        "Classic Yellow",
        "Fenix Orange",
        "Cyber Cyan",
        "Tactical Amber",
        "Night Ops Red",
        "Phosphor Green",
        "Stealth Mono",
        "Starbucks Green",
        "Titanium Gray",
        "Coyote FDE"
    ];

    const THEMES as Array<Array<Number>> = [
        // primary,  secondary, accent,    badge,     sub,       dim
        [ 0xFFE600, 0xFFFFFF,  0xFF3030,  0x1E90FF,  0xD0D0D0,  0x808080 ], // 0 Classic Yellow
        [ 0xFF5500, 0xFFFFFF,  0x00D8FF,  0x00D8FF,  0xD0D0D0,  0x884422 ], // 1 Fenix Orange & Cyan
        [ 0x00E5FF, 0xFFFFFF,  0xFF2E63,  0xA855F7,  0xB8E8F0,  0x3A7A88 ], // 2 Cyber Cyan & Coral
        [ 0xFF9900, 0xFFE8C2,  0xFF4500,  0xFFB84D,  0xC8A878,  0x805018 ], // 3 Tactical Amber
        [ 0xFF2A2A, 0xD8D8D8,  0xB01818,  0xFF4444,  0x999999,  0x681A1A ], // 4 Night Ops Red
        [ 0x00FF66, 0xFFFFFF,  0xFFB000,  0x00D8AA,  0xB8E8C8,  0x2B7A4A ], // 5 Phosphor Green
        [ 0xFFFFFF, 0xD0D0D0,  0xFF3030,  0x9A9A9A,  0x909090,  0x686868 ], // 6 Stealth Mono + Red
        [ 0x00B85C, 0xF4F7FA,  0xA8B3C2,  0x00C864,  0x8E99A8,  0x1E5C3A ], // 7 Starbucks Steel & Green
        [ 0xB8C2CC, 0xFFFFFF,  0x8494A7,  0x7C93AD,  0x8A94A0,  0x555E68 ], // 8 Titanium Slate Gray
        [ 0xD4A359, 0xF2E6D0,  0x7DA34A,  0x7DA34A,  0xA89474,  0x6E542E ]  // 9 Coyote FDE & Olive
    ];

    // Rim field IDs (0..13 original, 14..19 tactical/field)
    const RF_KCAL     = 0;
    const RF_HUMI     = 1;
    const RF_UTC      = 2;
    const RF_STEPS    = 3;
    const RF_DIST     = 4;
    const RF_BODY     = 5;
    const RF_STRESS   = 6;
    const RF_FEEL     = 7;
    const RF_WIND     = 8;
    const RF_RAIN     = 9;
    const RF_BAT_DAYS = 10;
    const RF_ACT_MIN  = 11;
    const RF_WEEK     = 12;
    const RF_OFF      = 13;
    const RF_MGRS     = 14;
    const RF_GEO      = 15;
    const RF_MOON     = 16;
    const RF_LIGHT    = 17;
    const RF_ZULU     = 18;
    const RF_DOY      = 19;

    const RIM_NAMES as Array<String> = [
        "Calories",
        "Humidity",
        "UTC Time",
        "Steps",
        "Distance",
        "Body Battery",
        "Stress",
        "Feels Like",
        "Wind Speed",
        "Rain %",
        "Battery Days",
        "Active Min",
        "Week #",
        "Off",
        "MGRS Grid",
        "Geo Coords",
        "Moon Illum %",
        "BMNT / EENT",
        "Zulu (HHMMZ)",
        "Julian DOY"
    ];

    // Corner badge IDs (0..9 original, 10 moon illumination ring)
    const CB_BT       = 0;
    const CB_NOTIF    = 1;
    const CB_DND      = 2;
    const CB_STEPS    = 3;
    const CB_BODY     = 4;
    const CB_STRESS   = 5;
    const CB_ACT_MIN  = 6;
    const CB_ALARMS   = 7;
    const CB_RAIN     = 8;
    const CB_OFF      = 9;
    const CB_MOON     = 10;

    const CORNER_NAMES as Array<String> = [
        "Bluetooth",
        "Notifications",
        "Do Not Disturb",
        "Step Goal",
        "Body Battery",
        "Stress",
        "Active Min",
        "Alarms",
        "Rain %",
        "Off",
        "Moon Illum %"
    ];

    const ALL_NUM_KEYS as Array<String> = [
        "theme", "rim11", "rim1", "rim9", "rim7", "rim5",
        "cornerTL", "cornerTR", "cornerBL", "cornerBR"
    ];

    const ALL_BOOL_KEYS as Array<String> = [
        "showSec", "redAod"
    ];

    // In-memory cache avoids hitting flash storage on every 1 Hz onUpdate()
    var _cache as Dictionary<String, Object> = {};

    function parseNum(v as Object?) as Number? {
        if (v instanceof Number) {
            return v;
        } else if (v instanceof String || v instanceof Float || v instanceof Double || v instanceof Long) {
            return v.toNumber();
        }
        return null;
    }

    function parseBool(v as Object?) as Boolean? {
        if (v instanceof Boolean) {
            return v;
        } else if (v instanceof Number) {
            return (v != 0);
        } else if (v instanceof String) {
            return v.equals("true") || v.equals("1");
        }
        return null;
    }

    function clearCache() as Void {
        _cache = {};
    }

    // Called from AppBase.onSettingsChanged() when Connect IQ phone app pushes new settings
    function syncFromProperties() as Void {
        for (var i = 0; i < ALL_NUM_KEYS.size(); i++) {
            var k = ALL_NUM_KEYS[i];
            try {
                var n = parseNum(Properties.getValue(k));
                if (n != null) {
                    Storage.setValue("cfg_" + k, n);
                    _cache[k] = n;
                }
            } catch (e) {
            }
        }
        for (var j = 0; j < ALL_BOOL_KEYS.size(); j++) {
            var bk = ALL_BOOL_KEYS[j];
            try {
                var b = parseBool(Properties.getValue(bk));
                if (b != null) {
                    Storage.setValue("cfg_" + bk, b);
                    _cache[bk] = b;
                }
            } catch (e) {
            }
        }
    }

    function getNum(key as String, def as Number, maxVal as Number) as Number {
        if (_cache.hasKey(key)) {
            var cv = parseNum(_cache[key]);
            if (cv != null && cv >= 0 && cv <= maxVal) {
                return cv;
            }
        }
        // 1. Check persistent Storage first (reliably written by on-watch Customize Menu2)
        try {
            var sv = parseNum(Storage.getValue("cfg_" + key));
            if (sv != null && sv >= 0 && sv <= maxVal) {
                _cache[key] = sv;
                return sv;
            }
        } catch (e) {
        }
        // 2. Fall back to Properties (default XML or Connect IQ phone app)
        try {
            var pv = parseNum(Properties.getValue(key));
            if (pv != null && pv >= 0 && pv <= maxVal) {
                _cache[key] = pv;
                return pv;
            }
        } catch (e) {
        }
        _cache[key] = def;
        return def;
    }

    function getBool(key as String, def as Boolean) as Boolean {
        if (_cache.hasKey(key)) {
            var cb = parseBool(_cache[key]);
            if (cb != null) {
                return cb;
            }
        }
        try {
            var sb = parseBool(Storage.getValue("cfg_" + key));
            if (sb != null) {
                _cache[key] = sb;
                return sb;
            }
        } catch (e) {
        }
        try {
            var pb = parseBool(Properties.getValue(key));
            if (pb != null) {
                _cache[key] = pb;
                return pb;
            }
        } catch (e) {
        }
        _cache[key] = def;
        return def;
    }

    // Writes to Storage (authoritative for on-watch Customize) + RAM cache + Properties
    function setVal(key as String, val as Number or Boolean) as Void {
        _cache[key] = val;
        try {
            Storage.setValue("cfg_" + key, val);
        } catch (e) {
        }
        try {
            Properties.setValue(key, val);
        } catch (e) {
        }
    }

    function getPalette() as Array<Number> {
        var idx = getNum("theme", 1, THEMES.size() - 1);
        return THEMES[idx];
    }

    function getThemeName() as String {
        return THEME_NAMES[getNum("theme", 1, THEME_NAMES.size() - 1)];
    }

    function getRimName(key as String, def as Number) as String {
        return RIM_NAMES[getNum(key, def, RIM_NAMES.size() - 1)];
    }

    function getCornerName(key as String, def as Number) as String {
        return CORNER_NAMES[getNum(key, def, CORNER_NAMES.size() - 1)];
    }
}
