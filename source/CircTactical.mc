import Toybox.Activity;
import Toybox.Application.Storage;
import Toybox.Lang;
import Toybox.Math;
import Toybox.Position;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.Weather;

module CircTactical {

    function isValidLatLon(lat as Double, lon as Double) as Boolean {
        if (lat < -90.0d || lat > 90.0d || lon < -180.0d || lon > 180.0d) {
            return false;
        }
        // Ignore Garmin's (0, 0) uninitialized sentinel
        if (lat > -0.001d && lat < 0.001d && lon > -0.001d && lon < 0.001d) {
            return false;
        }
        return true;
    }

    function cacheLatLon(lat as Double, lon as Double) as Void {
        try {
            Storage.setValue("lastLat", lat);
            Storage.setValue("lastLon", lon);
        } catch (e) {
        }
    }

    // Returns [latDeg, lonDeg] from Activity, Position, Weather, or persisted Storage cache (zero GPS drain)
    function getLatLonDeg() as Array<Double>? {
        var ai = Activity.getActivityInfo();
        if (ai != null && (ai has :currentLocation)) {
            var loc = ai.currentLocation;
            if (loc != null) {
                var deg = loc.toDegrees();
                var lat = deg[0].toDouble();
                var lon = deg[1].toDouble();
                if (isValidLatLon(lat, lon)) {
                    cacheLatLon(lat, lon);
                    return [ lat, lon ];
                }
            }
        }
        if (Toybox has :Position) {
            var pi = Position.getInfo();
            if (pi != null && pi.accuracy != Position.QUALITY_NOT_AVAILABLE && pi.position != null) {
                var pos = pi.position;
                if (pos != null) {
                    var deg = pos.toDegrees();
                    var lat = deg[0].toDouble();
                    var lon = deg[1].toDouble();
                    if (isValidLatLon(lat, lon)) {
                        cacheLatLon(lat, lon);
                        return [ lat, lon ];
                    }
                }
            }
        }
        if (Toybox has :Weather) {
            var c = Weather.getCurrentConditions();
            if (c != null && (c has :observationLocationPosition)) {
                var pos = c.observationLocationPosition;
                if (pos != null) {
                    var deg = pos.toDegrees();
                    var lat = deg[0].toDouble();
                    var lon = deg[1].toDouble();
                    if (isValidLatLon(lat, lon)) {
                        cacheLatLon(lat, lon);
                        return [ lat, lon ];
                    }
                }
            }
        }
        try {
            var cLat = Storage.getValue("lastLat");
            var cLon = Storage.getValue("lastLon");
            if ((cLat instanceof Double || cLat instanceof Float) && (cLon instanceof Double || cLon instanceof Float)) {
                var lat = cLat.toDouble();
                var lon = cLon.toDouble();
                if (isValidLatLon(lat, lon)) {
                    return [ lat, lon ];
                }
            }
        } catch (e) {
        }
        return null;
    }

    // Compact decimal degrees: e.g. "47.61N 122.33W"
    function geoStr() as String {
        var ll = getLatLonDeg();
        if (ll == null) {
            return "GEO NO FIX";
        }
        var lat = ll[0];
        var lon = ll[1];
        var ns = (lat >= 0.0d) ? "N" : "S";
        var ew = (lon >= 0.0d) ? "E" : "W";
        if (lat < 0.0d) { lat = -lat; }
        if (lon < 0.0d) { lon = -lon; }
        return lat.format("%.2f") + ns + " " + lon.format("%.2f") + ew;
    }

    // Military 4-digit MGRS grid (1 km square): e.g. "10T ET 50 72"
    function mgrsStr() as String {
        var ll = getLatLonDeg();
        if (ll == null) {
            return "MGRS NO FIX";
        }
        var lat = ll[0];
        var lon = ll[1];
        if (lat < -80.0d || lat >= 84.0d) {
            return "MGRS POLAR";
        }

        // UTM Zone with Norway & Svalbard exceptions
        var zone = Math.floor((lon + 180.0d) / 6.0d).toNumber() + 1;
        if (lat >= 56.0d && lat < 64.0d && lon >= 3.0d && lon < 12.0d) {
            zone = 32;
        } else if (lat >= 72.0d && lat < 84.0d) {
            if (lon >= 0.0d && lon < 9.0d)       { zone = 31; }
            else if (lon >= 9.0d && lon < 21.0d) { zone = 33; }
            else if (lon >= 21.0d && lon < 33.0d){ zone = 35; }
            else if (lon >= 33.0d && lon < 42.0d){ zone = 37; }
        }

        // Latitude band letter (C..X omitting I, O)
        var bands = "CDEFGHJKLMNPQRSTUVWX";
        var bIdx = Math.floor((lat + 80.0d) / 8.0d).toNumber();
        if (bIdx < 0) { bIdx = 0; }
        if (bIdx > 19) { bIdx = 19; }
        var band = bands.substring(bIdx, bIdx + 1);
        if (band == null) { band = ""; }

        // WGS84 Transverse Mercator -> UTM Easting / Northing
        var a = 6378137.0d;
        var f = 1.0d / 298.257223563d;
        var e2 = f * (2.0d - f);
        var ep2 = e2 / (1.0d - e2);
        var k0 = 0.9996d;

        var phi = lat * Math.PI / 180.0d;
        var lam = lon * Math.PI / 180.0d;
        var lam0 = (((zone - 1) * 6 - 180) + 3) * Math.PI / 180.0d;

        var sinP = Math.sin(phi);
        var cosP = Math.cos(phi);
        var tanP = Math.tan(phi);

        var N = a / Math.sqrt(1.0d - e2 * sinP * sinP);
        var T = tanP * tanP;
        var C = ep2 * cosP * cosP;
        var A = cosP * (lam - lam0);

        var e4 = e2 * e2;
        var e6 = e4 * e2;
        var M = a * (
            (1.0d - e2 / 4.0d - 3.0d * e4 / 64.0d - 5.0d * e6 / 256.0d) * phi
            - (3.0d * e2 / 8.0d + 3.0d * e4 / 32.0d + 45.0d * e6 / 1024.0d) * Math.sin(2.0d * phi)
            + (15.0d * e4 / 256.0d + 45.0d * e6 / 1024.0d) * Math.sin(4.0d * phi)
            - (35.0d * e6 / 3072.0d) * Math.sin(6.0d * phi)
        );

        var easting = k0 * N * (
            A + (1.0d - T + C) * A * A * A / 6.0d
            + (5.0d - 18.0d * T + T * T + 72.0d * C - 58.0d * ep2) * A * A * A * A * A / 120.0d
        ) + 500000.0d;

        var northing = k0 * (
            M + N * tanP * (
                A * A / 2.0d
                + (5.0d - T + 9.0d * C + 4.0d * C * C) * A * A * A * A / 24.0d
                + (61.0d - 58.0d * T + T * T + 600.0d * C - 330.0d * ep2) * A * A * A * A * A * A / 720.0d
            )
        );
        if (lat < 0.0d) {
            northing += 10000000.0d;
        }

        // 100 km grid square letters (WGS84 / AA scheme)
        var setNum = zone % 6;
        if (setNum == 0) { setNum = 6; }

        var colSet = "";
        if (setNum == 1 || setNum == 4)      { colSet = "ABCDEFGH"; }
        else if (setNum == 2 || setNum == 5) { colSet = "JKLMNPQR"; }
        else                                 { colSet = "STUVWXYZ"; }

        var e100k = Math.floor(easting / 100000.0d).toNumber();
        var colIdx = e100k - 1;
        if (colIdx < 0) { colIdx = 0; }
        if (colIdx > 7) { colIdx = 7; }
        var colChar = colSet.substring(colIdx, colIdx + 1);
        if (colChar == null) { colChar = ""; }

        var rowSet = "ABCDEFGHJKLMNPQRSTUV";
        var n100k = Math.floor(northing / 100000.0d).toNumber();
        var rowOffset = ((setNum % 2) == 0) ? 5 : 0;
        var rowIdx = (n100k + rowOffset) % 20;
        var rowChar = rowSet.substring(rowIdx, rowIdx + 1);
        if (rowChar == null) { rowChar = ""; }

        // 4-digit grid (1 km Easting & Northing inside the 100 km square)
        var eKm = (Math.floor(easting / 1000.0d).toNumber()) % 100;
        var nKm = (Math.floor(northing / 1000.0d).toNumber()) % 100;

        return zone.toString() + band + " " + colChar + rowChar + " "
             + eKm.format("%02d") + " " + nKm.format("%02d");
    }

    // Lunar cycle phase 0.0 (new) .. 0.5 (full) .. 1.0 (new)
    function moonPhase() as Double {
        var synodic = 29.530588853d;
        var refNewMoon = 947182440; // 2000-01-06 18:14 UTC
        var days = (Time.now().value() - refNewMoon) / 86400.0d;
        var cycles = days / synodic;
        return cycles - Math.floor(cycles);
    }

    // Lunar illumination percentage (0..100)
    function moonIllumPct() as Number {
        var p = moonPhase();
        var pct = Math.round((1.0d - Math.cos(2.0d * Math.PI * p)) * 50.0d).toNumber();
        if (pct < 0) { pct = 0; }
        if (pct > 100) { pct = 100; }
        return pct;
    }

    // Military Zulu time: e.g. "ZULU 0055Z"
    function zuluStr() as String {
        var u = Gregorian.utcInfo(Time.now(), Time.FORMAT_SHORT);
        return "ZULU " + u.hour.format("%02d") + u.min.format("%02d") + "Z";
    }

    // Julian Day of Year (001..366)
    function dayOfYear() as Number {
        var now = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        var jan1 = Gregorian.moment({
            :year => now.year, :month => 1, :day => 1, :hour => 0, :minute => 0, :second => 0
        });
        var d = ((Time.now().value() - jan1.value()) / 86400) + 1;
        if (d < 1) { d = 1; }
        if (d > 366) { d = 366; }
        return d;
    }

    function doyStr() as String {
        return "DOY " + dayOfYear().format("%03d");
    }

    // Compute local minutes-from-midnight for solar event at given zenith (90.833=sun, 96.0=civil twilight)
    // Returns [morningMin, eveningMin] or null if polar day/night
    function solarTimesMin(latDeg as Double, lonDeg as Double, zenithDeg as Double) as Array<Number>? {
        var doy = dayOfYear().toDouble();
        var gamma = 2.0d * Math.PI / 365.0d * (doy - 1.0d);

        var eqtime = 229.18d * (
            0.000075d
            + 0.001868d * Math.cos(gamma)
            - 0.032077d * Math.sin(gamma)
            - 0.014615d * Math.cos(2.0d * gamma)
            - 0.040849d * Math.sin(2.0d * gamma)
        );

        var decl = 0.006918d
            - 0.399912d * Math.cos(gamma)
            + 0.070257d * Math.sin(gamma)
            - 0.006758d * Math.cos(2.0d * gamma)
            + 0.000907d * Math.sin(2.0d * gamma)
            - 0.002697d * Math.cos(3.0d * gamma)
            + 0.00148d  * Math.sin(3.0d * gamma);

        var latRad = latDeg * Math.PI / 180.0d;
        var zenRad = zenithDeg * Math.PI / 180.0d;
        var cosHa = (Math.cos(zenRad) / (Math.cos(latRad) * Math.cos(decl))) - (Math.tan(latRad) * Math.tan(decl));
        if (cosHa > 1.0d || cosHa < -1.0d) {
            return null;
        }
        var haDeg = Math.acos(cosHa) * 180.0d / Math.PI;
        var tzMin = System.getClockTime().timeZoneOffset / 60.0d;

        var amUtc = 720.0d - 4.0d * (lonDeg + haDeg) - eqtime;
        var pmUtc = 720.0d - 4.0d * (lonDeg - haDeg) - eqtime;

        var amLoc = (Math.round(amUtc + tzMin).toNumber() + 2880) % 1440;
        var pmLoc = (Math.round(pmUtc + tzMin).toNumber() + 2880) % 1440;
        return [ amLoc, pmLoc ];
    }

    function fmtMin(mins as Number) as String {
        var h = (mins / 60) % 24;
        var m = mins % 60;
        return h.format("%02d") + ":" + m.format("%02d");
    }

    // Next upcoming light event: BMNT -> RISE -> SET -> EENT (24h local tactical time)
    function nextLightEventStr() as String {
        var ll = getLatLonDeg();
        if (ll == null) {
            return "LIGHT NO FIX";
        }
        var tw = solarTimesMin(ll[0], ll[1], 96.0d);    // Civil twilight (BMNT / EENT)
        var sn = solarTimesMin(ll[0], ll[1], 90.833d);  // Sunrise / Sunset
        if (tw == null || sn == null) {
            return "LIGHT POLAR";
        }
        var ct = System.getClockTime();
        var nowMin = ct.hour * 60 + ct.min;

        if (nowMin < tw[0]) {
            return "BMNT " + fmtMin(tw[0]);
        } else if (nowMin < sn[0]) {
            return "RISE " + fmtMin(sn[0]);
        } else if (nowMin < sn[1]) {
            return "SET " + fmtMin(sn[1]);
        } else if (nowMin < tw[1]) {
            return "EENT " + fmtMin(tw[1]);
        }
        return "BMNT " + fmtMin(tw[0]);
    }
}
