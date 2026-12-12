import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.SensorHistory;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;
import Toybox.Weather;

// Designed on a 390 x 390 grid (vivoactive 6). Positions go through sc().
// Supports 7 AMOLED colorways, 5 swappable curved rim fields, and 4 swappable corner badges.
class CircView extends WatchUi.WatchFace {

    private var _lowPower as Boolean = false;
    private var _vfont as Graphics.VectorFont? = null;
    private var _vfontSm as Graphics.VectorFont? = null;
    private var _fHour as Graphics.VectorFont? = null;
    private var _fMin as Graphics.VectorFont? = null;
    private var _fSec as Graphics.VectorFont? = null;
    private var _fDate as Graphics.VectorFont? = null;
    private var _fData as Graphics.VectorFont? = null;
    private var _fNotif as Graphics.VectorFont? = null;
    private var _fAod as Graphics.VectorFont? = null;

    // Active theme colors (reloaded on draw so live settings apply immediately)
    private var _cPrimary as Number = 0xFFE600;
    private var _cSecondary as Number = 0xFFFFFF;
    private var _cAccent as Number = 0xFF3030;
    private var _cBadge as Number = 0x1E90FF;
    private var _cSub as Number = 0xD0D0D0;
    private var _cDim as Number = 0x808080;

    // Fixed semantic colors
    private const C_GREEN = 0x00E070;
    private const C_GRAY  = 0x606060;
    private const C_TRACK = 0x262C36;
    private const C_CARD  = 0x151B25;
    private const C_BLUE  = 0x1E90FF;
    private const C_NONE  = Graphics.COLOR_TRANSPARENT;

    // rim geometry (390 grid): clockwise text sits at RIM_IN, counter-clockwise at RIM_OUT
    private const RIM_IN   = 165;
    private const RIM_OUT  = 188;
    private const RIM_FONT = 25;

    function initialize() {
        WatchFace.initialize();
    }

    private function loadVFont(dc as Dc, faces as Array<String>, size as Number) as Graphics.VectorFont? {
        if (Graphics has :getVectorFont) {
            return Graphics.getVectorFont({
                :face => faces,
                :size => sc(dc, size)
            });
        }
        return null;
    }

    function onLayout(dc as Dc) as Void {
        var bold = ["RobotoCondensedBold", "BionicBold", "RobotoRegular"];
        var heavy = ["BionicBold", "RobotoCondensedBold", "RobotoRegular"];
        _vfont   = loadVFont(dc, bold, RIM_FONT);
        _vfontSm = loadVFont(dc, bold, 22);
        _fHour   = loadVFont(dc, heavy, 126);
        _fMin   = loadVFont(dc, heavy, 70);
        _fSec   = loadVFont(dc, bold, 34);
        _fDate  = loadVFont(dc, bold, 32);
        _fData  = loadVFont(dc, bold, 30);
        _fNotif = loadVFont(dc, bold, 22);
        _fAod   = loadVFont(dc, bold, 68);
    }

    function onShow() as Void {
        CircConfig.clearCache();
    }

    function onEnterSleep() as Void {
        _lowPower = true;
        WatchUi.requestUpdate();
    }

    function onExitSleep() as Void {
        _lowPower = false;
        WatchUi.requestUpdate();
    }

    private function loadTheme() as Void {
        var p = CircConfig.getPalette();
        _cPrimary   = p[CircConfig.P_PRIMARY];
        _cSecondary = p[CircConfig.P_SECONDARY];
        _cAccent    = p[CircConfig.P_ACCENT];
        _cBadge     = p[CircConfig.P_BADGE];
        _cSub       = p[CircConfig.P_SUB];
        _cDim       = p[CircConfig.P_DIM];
    }

    function onUpdate(dc as Dc) as Void {
        loadTheme();
        if (dc has :setAntiAlias) {
            dc.setAntiAlias(true);
        }
        dc.setColor(_cSecondary, Graphics.COLOR_BLACK);
        dc.clear();

        if (_lowPower) {
            drawLowPower(dc);
        } else {
            drawFull(dc);
        }
    }

    // ------------------------------------------------------------ helpers
    private function sc(dc as Dc, v as Number) as Number {
        return dc.getWidth() * v / 390;
    }

    private function timeStrings() as Array<String> {
        var t = System.getClockTime();
        var hr = t.hour;
        if (!System.getDeviceSettings().is24Hour) {
            hr = hr % 12;
            if (hr == 0) {
                hr = 12;
            }
        }
        return [ hr.format("%02d"), t.min.format("%02d") ];
    }

    private function cToDisplay(c as Numeric, ds as DeviceSettings) as Number {
        var cf = c.toFloat();
        if (ds.temperatureUnits == System.UNIT_STATUTE) {
            return Math.round(cf * 9.0 / 5.0 + 32.0).toNumber();
        }
        return Math.round(cf).toNumber();
    }

    private function getBodyBattery() as Number? {
        if (Toybox has :SensorHistory && (SensorHistory has :getBodyBatteryHistory)) {
            var it = SensorHistory.getBodyBatteryHistory({
                :period => 1,
                :order => SensorHistory.ORDER_NEWEST_FIRST
            });
            var s = it.next();
            if (s != null) {
                var d = s.data;
                if (d != null) {
                    return d.toNumber();
                }
            }
        }
        return null;
    }

    private function getStress() as Number? {
        if (Toybox has :SensorHistory && (SensorHistory has :getStressHistory)) {
            var it = SensorHistory.getStressHistory({
                :period => 1,
                :order => SensorHistory.ORDER_NEWEST_FIRST
            });
            var s = it.next();
            if (s != null) {
                var d = s.data;
                if (d != null) {
                    return d.toNumber();
                }
            }
        }
        return null;
    }

    private function getRainChance() as Number? {
        if (Toybox has :Weather) {
            var c = Weather.getCurrentConditions();
            if (c != null) {
                var pc = c.precipitationChance;
                if (pc != null) {
                    return pc.toNumber();
                }
            }
        }
        return null;
    }

    // ------------------------------------------------------------ always-on
    private function drawLowPower(dc as Dc) as Void {
        var cx = dc.getWidth() / 2;
        var cy = dc.getHeight() / 2;
        var t = timeStrings();
        var m = System.getClockTime().min;
        var oy = ((m % 3) - 1) * sc(dc, 70);
        var ox = (((m / 3) % 3) - 1) * sc(dc, 20);

        var aodFont = (_fAod != null) ? _fAod : Graphics.FONT_NUMBER_MEDIUM;
        var aodCol = CircConfig.getBool("redAod", true) ? 0x660000 : _cDim;
        dc.setColor(aodCol, C_NONE);
        dc.drawText(cx + ox, cy + oy, aodFont,
                    t[0] + ":" + t[1],
                    Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // ------------------------------------------------------------ full face
    private function drawFull(dc as Dc) as Void {
        var w = dc.getWidth();
        var cx = w / 2;
        var cy = dc.getHeight() / 2;
        var ds = System.getDeviceSettings();
        var info = ActivityMonitor.getInfo();

        drawRim(dc, cx, cy, ds, info);
        drawWeather(dc, ds);
        drawBadges(dc, ds, info);
        drawTime(dc);
        drawDateBox(dc);
        drawBottom(dc);
    }

    // ---- rim: live gauge arcs, accent separator dots, 5 swappable curved fields ----
    private function drawRim(dc as Dc, cx as Number, cy as Number,
                             ds as DeviceSettings, info as ActivityMonitor.Info) as Void {
        var maxRf = CircConfig.RIM_NAMES.size() - 1;
        var f11 = CircConfig.getNum("rim11", CircConfig.RF_MGRS,  maxRf);
        var f1  = CircConfig.getNum("rim1",  CircConfig.RF_LIGHT, maxRf);
        var f9  = CircConfig.getNum("rim9",  CircConfig.RF_ZULU,  maxRf);
        var f7  = CircConfig.getNum("rim7",  CircConfig.RF_GEO,   maxRf);
        var f5  = CircConfig.getNum("rim5",  CircConfig.RF_MOON,  maxRf);

        var innerR = sc(dc, 160);
        // 5 segmented gauge arcs (1h, 11h, 9h, 7h, 5h), leaving 3h open for the date card
        drawRimArc(dc, cx, cy, innerR, 35,  50, f1,  info);
        drawRimArc(dc, cx, cy, innerR, 95,  50, f11, info);
        drawRimArc(dc, cx, cy, innerR, 155, 50, f9,  info);
        drawRimArc(dc, cx, cy, innerR, 215, 50, f7,  info);
        drawRimArc(dc, cx, cy, innerR, 275, 50, f5,  info);

        // sleek accent separator dots every 60 degrees
        var dotR = sc(dc, 177);
        var angles = [90, 30, 330, 270, 210, 150];
        dc.setColor(_cAccent, C_NONE);
        for (var i = 0; i < angles.size(); i++) {
            var a = angles[i] * Math.PI / 180.0;
            var dx = cx + (dotR * Math.cos(a)).toNumber();
            var dy = cy - (dotR * Math.sin(a)).toNumber();
            dc.fillCircle(dx, dy, sc(dc, 3));
        }

        rimText(dc, rimFieldStr(f11, ds, info), 120, true);
        rimText(dc, rimFieldStr(f1,  ds, info), 60,  true);
        rimText(dc, rimFieldStr(f9,  ds, info), 180, true);
        rimText(dc, rimFieldStr(f7,  ds, info), 240, false);
        rimText(dc, rimFieldStr(f5,  ds, info), 300, false);
    }

    private function drawRimArc(dc as Dc, cx as Number, cy as Number, r as Number,
                                startDeg as Number, spanDeg as Number,
                                fid as Number, info as ActivityMonitor.Info) as Void {
        if (fid == CircConfig.RF_OFF) {
            return;
        }
        // Subtle dark track
        dc.setPenWidth(sc(dc, 4));
        dc.setColor(C_TRACK, C_NONE);
        dc.drawArc(cx, cy, r, Graphics.ARC_COUNTER_CLOCKWISE, startDeg, startDeg + spanDeg);

        // Live progress fill for percentage/goal metrics, crisp highlight for static metrics
        var pct = rimFieldPct(fid, info);
        if (pct >= 0.0) {
            if (pct > 1.0) { pct = 1.0; }
            var fillDeg = (spanDeg * pct).toNumber();
            if (fillDeg > 1) {
                dc.setColor((pct >= 1.0) ? C_GREEN : _cPrimary, C_NONE);
                dc.drawArc(cx, cy, r, Graphics.ARC_COUNTER_CLOCKWISE, startDeg, startDeg + fillDeg);
            }
        } else {
            dc.setPenWidth(sc(dc, 2));
            dc.setColor(_cPrimary, C_NONE);
            dc.drawArc(cx, cy, r, Graphics.ARC_COUNTER_CLOCKWISE, startDeg + 4, startDeg + spanDeg - 4);
        }
        dc.setPenWidth(1);
    }

    // Returns 0.0..1.0+ for gauge-capable rim fields, or -1.0 for non-gauge metrics
    private function rimFieldPct(fid as Number, info as ActivityMonitor.Info) as Float {
        if (fid == CircConfig.RF_STEPS) {
            var s = info.steps;
            var g = info.stepGoal;
            if (s != null && g != null && g > 0) { return s.toFloat() / g; }
            return 0.0;
        } else if (fid == CircConfig.RF_BODY) {
            var bb = getBodyBattery();
            return (bb != null) ? (bb.toFloat() / 100.0) : 0.0;
        } else if (fid == CircConfig.RF_STRESS) {
            var st = getStress();
            return (st != null) ? (st.toFloat() / 100.0) : 0.0;
        } else if (fid == CircConfig.RF_RAIN) {
            var rc = getRainChance();
            return (rc != null) ? (rc.toFloat() / 100.0) : 0.0;
        } else if (fid == CircConfig.RF_BAT_DAYS) {
            return System.getSystemStats().battery / 100.0;
        } else if (fid == CircConfig.RF_ACT_MIN) {
            var am = info.activeMinutesWeek;
            var g = info.activeMinutesWeekGoal;
            var t = (am != null) ? am.total : 0;
            var tgt = (g != null && g > 0) ? g : 150;
            return t.toFloat() / tgt;
        } else if (fid == CircConfig.RF_MOON) {
            return CircTactical.moonIllumPct().toFloat() / 100.0;
        }
        return -1.0;
    }

    private function rimFieldStr(fid as Number, ds as DeviceSettings,
                                 info as ActivityMonitor.Info) as String {
        if (fid == CircConfig.RF_OFF) {
            return "";
        } else if (fid == CircConfig.RF_KCAL) {
            var cal = info.calories;
            return "KCAL " + ((cal != null) ? cal.toString() : "--");
        } else if (fid == CircConfig.RF_HUMI) {
            return "HUMI " + humiStr();
        } else if (fid == CircConfig.RF_UTC) {
            return "UTC " + utcStr();
        } else if (fid == CircConfig.RF_STEPS) {
            var s = info.steps;
            return "STEPS " + ((s != null) ? s.toString() : "--");
        } else if (fid == CircConfig.RF_DIST) {
            return "DIST " + distStr(info, ds);
        } else if (fid == CircConfig.RF_BODY) {
            var bb = getBodyBattery();
            return "BODY " + ((bb != null) ? bb.toString() : "--");
        } else if (fid == CircConfig.RF_STRESS) {
            var st = getStress();
            return "STRS " + ((st != null) ? st.toString() : "--");
        } else if (fid == CircConfig.RF_FEEL) {
            if (Toybox has :Weather) {
                var c = Weather.getCurrentConditions();
                if (c != null) {
                    var fl = c.feelsLikeTemperature;
                    if (fl != null) {
                        return "FEEL " + cToDisplay(fl, ds).format("%d") + "°";
                    }
                }
            }
            return "FEEL --";
        } else if (fid == CircConfig.RF_WIND) {
            if (Toybox has :Weather) {
                var c = Weather.getCurrentConditions();
                if (c != null) {
                    var ws = c.windSpeed;
                    if (ws != null) {
                        if (ds.distanceUnits == System.UNIT_METRIC) {
                            return "WIND " + Math.round(ws * 3.6).toNumber().toString() + "K";
                        }
                        return "WIND " + Math.round(ws * 2.23694).toNumber().toString() + "M";
                    }
                }
            }
            return "WIND --";
        } else if (fid == CircConfig.RF_RAIN) {
            var rc = getRainChance();
            return "RAIN " + ((rc != null) ? (rc.toString() + "%") : "--");
        } else if (fid == CircConfig.RF_BAT_DAYS) {
            var stats = System.getSystemStats();
            if (stats has :batteryInDays) {
                var d = stats.batteryInDays;
                if (d != null) {
                    return "BAT " + Math.round(d).toNumber().toString() + "D";
                }
            }
            return "BAT " + stats.battery.toNumber().toString() + "%";
        } else if (fid == CircConfig.RF_ACT_MIN) {
            var am = info.activeMinutesWeek;
            if (am != null) {
                return "ACT " + am.total.toString() + "M";
            }
            return "ACT --";
        } else if (fid == CircConfig.RF_WEEK) {
            return "WEEK " + weekOfYear().format("%02d");
        } else if (fid == CircConfig.RF_MGRS) {
            return CircTactical.mgrsStr();
        } else if (fid == CircConfig.RF_GEO) {
            return CircTactical.geoStr();
        } else if (fid == CircConfig.RF_MOON) {
            return "MOON " + CircTactical.moonIllumPct().toString() + "%";
        } else if (fid == CircConfig.RF_LIGHT) {
            return CircTactical.nextLightEventStr();
        } else if (fid == CircConfig.RF_ZULU) {
            return CircTactical.zuluStr();
        } else if (fid == CircConfig.RF_DOY) {
            return CircTactical.doyStr();
        }
        return "";
    }

    private function weekOfYear() as Number {
        var now = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        var jan1 = Gregorian.moment({
            :year => now.year, :month => 1, :day => 1, :hour => 0, :minute => 0, :second => 0
        });
        var dayOfYear = ((Time.now().value() - jan1.value()) / 86400) + 1;
        var wk = ((dayOfYear - 1) / 7) + 1;
        return (wk > 53) ? 53 : wk;
    }

    private function rimText(dc as Dc, text as String, angle as Number, cw as Boolean) as Void {
        if (text.length() == 0) {
            return;
        }
        var cx = dc.getWidth() / 2;
        var cy = dc.getHeight() / 2;
        dc.setColor(_cSecondary, C_NONE);

        var vf = (text.length() >= 11 && _vfontSm != null) ? _vfontSm : _vfont;
        if (vf != null && (dc has :drawRadialText)) {
            var dir = cw ? Graphics.RADIAL_TEXT_DIRECTION_CLOCKWISE
                         : Graphics.RADIAL_TEXT_DIRECTION_COUNTER_CLOCKWISE;
            var r = cw ? sc(dc, RIM_IN) : sc(dc, RIM_OUT);
            dc.drawRadialText(cx, cy, vf, text, Graphics.TEXT_JUSTIFY_CENTER,
                              angle, r, dir);
        } else {
            var a = angle * Math.PI / 180.0;
            var rr = sc(dc, 178);
            var x = cx + (rr * Math.cos(a)).toNumber();
            var y = cy - (rr * Math.sin(a)).toNumber();
            dc.drawText(x, y, Graphics.FONT_XTINY, text,
                        Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        }
    }

    private function humiStr() as String {
        if (Toybox has :Weather) {
            var c = Weather.getCurrentConditions();
            if (c != null) {
                var rh = c.relativeHumidity;
                if (rh != null) {
                    return rh.format("%d") + "%";
                }
            }
        }
        return "--";
    }

    private function utcStr() as String {
        var u = Gregorian.utcInfo(Time.now(), Time.FORMAT_SHORT);
        return u.hour.format("%02d") + ":" + u.min.format("%02d");
    }

    private function distStr(info as ActivityMonitor.Info, ds as DeviceSettings) as String {
        var d = info.distance;  // centimeters
        if (d == null) {
            return "--";
        }
        if (ds.distanceUnits == System.UNIT_METRIC) {
            return (d / 100000.0).format("%.2f");
        }
        return (d / 160934.4).format("%.2f");
    }

    // ---- top center: weather icon + temp + high/low ----
    private function drawWeather(dc as Dc, ds as DeviceSettings) as Void {
        var line1 = "--";
        var line2 = "";
        var cond = null;
        if (Toybox has :Weather) {
            var c = Weather.getCurrentConditions();
            if (c != null) {
                cond = c.condition;
                var temp = c.temperature;
                if (temp != null) {
                    line1 = cToDisplay(temp, ds).format("%d") + "°";
                }
                var hi = c.highTemperature;
                var lo = c.lowTemperature;
                if (hi != null && lo != null) {
                    line2 = cToDisplay(hi, ds).format("%d") + "/"
                          + cToDisplay(lo, ds).format("%d");
                }
            }
        }
        drawWeatherIcon(dc, sc(dc, 150), sc(dc, 82), cond);

        var dataFont = (_fData != null) ? _fData : Graphics.FONT_TINY;
        dc.setColor(_cSecondary, C_NONE);
        dc.drawText(sc(dc, 186), sc(dc, 68), dataFont, line1,
                    Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.setColor(_cSub, C_NONE);
        dc.drawText(sc(dc, 186), sc(dc, 98), dataFont, line2,
                    Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    private function drawWeatherIcon(dc as Dc, x as Number, y as Number, cond as Number?) as Void {
        var isClear = (cond != null && (cond == Weather.CONDITION_CLEAR || cond == Weather.CONDITION_FAIR));
        var isRain = (cond != null && (cond == Weather.CONDITION_RAIN || cond == Weather.CONDITION_LIGHT_RAIN
            || cond == Weather.CONDITION_HEAVY_RAIN || cond == Weather.CONDITION_SHOWERS
            || cond == Weather.CONDITION_CHANCE_OF_SHOWERS || cond == Weather.CONDITION_SCATTERED_SHOWERS));
        var isStorm = (cond != null && (cond == Weather.CONDITION_THUNDERSTORMS
            || cond == Weather.CONDITION_SCATTERED_THUNDERSTORMS || cond == Weather.CONDITION_CHANCE_OF_THUNDERSTORMS));
        var isSnow = (cond != null && (cond == Weather.CONDITION_SNOW || cond == Weather.CONDITION_LIGHT_SNOW
            || cond == Weather.CONDITION_HEAVY_SNOW || cond == Weather.CONDITION_WINTRY_MIX));
        var isCloudy = (cond != null && (cond == Weather.CONDITION_CLOUDY || cond == Weather.CONDITION_MOSTLY_CLOUDY
            || cond == Weather.CONDITION_FOG || cond == Weather.CONDITION_MIST || cond == Weather.CONDITION_HAZE));

        if (isClear) {
            dc.setColor(0xFFE600, C_NONE);
            dc.fillCircle(x + sc(dc, 2), y, sc(dc, 13));
            return;
        }
        if (!isCloudy && !isRain && !isStorm && !isSnow) {
            dc.setColor(0xFFE600, C_NONE);
            dc.fillCircle(x + sc(dc, 10), y - sc(dc, 9), sc(dc, 10));
        }
        dc.setColor(0x909090, C_NONE);
        dc.fillCircle(x - sc(dc, 9), y + sc(dc, 4), sc(dc, 10));
        dc.fillCircle(x + sc(dc, 4), y - sc(dc, 2), sc(dc, 13));
        dc.fillCircle(x + sc(dc, 16), y + sc(dc, 5), sc(dc, 9));
        dc.fillRectangle(x - sc(dc, 9), y + sc(dc, 4), sc(dc, 25), sc(dc, 10));

        if (isRain) {
            dc.setColor(C_BLUE, C_NONE);
            dc.setPenWidth(sc(dc, 2));
            dc.drawLine(x - sc(dc, 6), y + sc(dc, 16), x - sc(dc, 9), y + sc(dc, 22));
            dc.drawLine(x + sc(dc, 3), y + sc(dc, 16), x, y + sc(dc, 22));
            dc.drawLine(x + sc(dc, 12), y + sc(dc, 16), x + sc(dc, 9), y + sc(dc, 22));
            dc.setPenWidth(1);
        } else if (isSnow) {
            dc.setColor(0xFFFFFF, C_NONE);
            dc.fillCircle(x - sc(dc, 6), y + sc(dc, 19), sc(dc, 2));
            dc.fillCircle(x + sc(dc, 4), y + sc(dc, 19), sc(dc, 2));
            dc.fillCircle(x + sc(dc, 13), y + sc(dc, 19), sc(dc, 2));
        } else if (isStorm) {
            dc.setColor(0xFFE600, C_NONE);
            dc.fillPolygon([
                [x + sc(dc, 5), y + sc(dc, 13)],
                [x - sc(dc, 2), y + sc(dc, 20)],
                [x + sc(dc, 3), y + sc(dc, 20)],
                [x, y + sc(dc, 26)],
                [x + sc(dc, 8), y + sc(dc, 18)],
                [x + sc(dc, 4), y + sc(dc, 18)]
            ]);
        }
    }

    // ---- four swappable corner badges ----
    private function drawBadges(dc as Dc, ds as DeviceSettings,
                                info as ActivityMonitor.Info) as Void {
        var r = sc(dc, 19);
        var maxCb = CircConfig.CORNER_NAMES.size() - 1;
        drawCornerBadge(dc, sc(dc, 96),  sc(dc, 114), r, CircConfig.getNum("cornerTL", CircConfig.CB_BT,    maxCb), ds, info);
        drawCornerBadge(dc, sc(dc, 294), sc(dc, 114), r, CircConfig.getNum("cornerTR", CircConfig.CB_NOTIF, maxCb), ds, info);
        drawCornerBadge(dc, sc(dc, 96),  sc(dc, 270), r, CircConfig.getNum("cornerBL", CircConfig.CB_BODY,  maxCb), ds, info);
        drawCornerBadge(dc, sc(dc, 294), sc(dc, 270), r, CircConfig.getNum("cornerBR", CircConfig.CB_STEPS, maxCb), ds, info);
    }

    private function drawCornerBadge(dc as Dc, x as Number, y as Number, r as Number,
                                     bid as Number, ds as DeviceSettings,
                                     info as ActivityMonitor.Info) as Void {
        var bFont = (_fNotif != null) ? _fNotif : Graphics.FONT_XTINY;

        if (bid == CircConfig.CB_OFF) {
            return;
        } else if (bid == CircConfig.CB_BT) {
            var btColor = ds.phoneConnected ? _cBadge : C_GRAY;
            ring(dc, x, y, r, btColor, 3);
            drawBluetoothGlyph(dc, x, y, btColor);
        } else if (bid == CircConfig.CB_NOTIF) {
            var n = ds.notificationCount;
            ring(dc, x, y, r, (n > 0) ? _cBadge : C_GRAY, 3);
            dc.setColor((n > 0) ? _cSecondary : C_GRAY, C_NONE);
            dc.drawText(x, y, bFont, n.toString(),
                        Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        } else if (bid == CircConfig.CB_DND) {
            var dnd = false;
            if (ds has :doNotDisturb) {
                dnd = ds.doNotDisturb;
            }
            ring(dc, x, y, r, dnd ? _cAccent : C_GRAY, 3);
            drawSpeakerGlyph(dc, x, y, dnd);
        } else if (bid == CircConfig.CB_STEPS) {
            var steps = info.steps;
            var goal = info.stepGoal;
            var pct = 0.0;
            if (steps != null && goal != null && goal > 0 && steps > 0) {
                pct = steps.toFloat() / goal;
            }
            var done = (pct >= 1.0);
            drawProgressRing(dc, x, y, r, pct, done ? C_GREEN : _cAccent);
            drawRunnerGlyph(dc, x, y, done ? C_GREEN : _cSecondary);
        } else if (bid == CircConfig.CB_BODY) {
            var bb = getBodyBattery();
            var pct = (bb != null) ? (bb.toFloat() / 100.0) : 0.0;
            drawProgressRing(dc, x, y, r, pct, _cBadge);
            dc.setColor((bb != null) ? _cSecondary : C_GRAY, C_NONE);
            dc.drawText(x, y, bFont, (bb != null) ? bb.toString() : "--",
                        Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        } else if (bid == CircConfig.CB_STRESS) {
            var st = getStress();
            var pct = (st != null) ? (st.toFloat() / 100.0) : 0.0;
            var col = _cBadge;
            if (st != null) {
                if (st >= 75) {
                    col = _cAccent;
                } else if (st >= 50) {
                    col = 0xFF9900;
                }
            }
            drawProgressRing(dc, x, y, r, pct, col);
            dc.setColor((st != null) ? _cSecondary : C_GRAY, C_NONE);
            dc.drawText(x, y, bFont, (st != null) ? st.toString() : "--",
                        Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        } else if (bid == CircConfig.CB_ACT_MIN) {
            var am = info.activeMinutesWeek;
            var goal = info.activeMinutesWeekGoal;
            var total = (am != null) ? am.total : 0;
            var target = (goal != null && goal > 0) ? goal : 150;
            var pct = total.toFloat() / target;
            var done = (pct >= 1.0);
            drawProgressRing(dc, x, y, r, pct, done ? C_GREEN : _cPrimary);
            dc.setColor(_cSecondary, C_NONE);
            dc.drawText(x, y, bFont, total.toString(),
                        Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        } else if (bid == CircConfig.CB_ALARMS) {
            var ac = ds.alarmCount;
            var col = (ac > 0) ? _cPrimary : C_GRAY;
            ring(dc, x, y, r, col, 3);
            dc.setColor((ac > 0) ? _cSecondary : C_GRAY, C_NONE);
            dc.drawText(x, y, bFont, ac.toString(),
                        Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        } else if (bid == CircConfig.CB_RAIN) {
            var rc = getRainChance();
            var pct = (rc != null) ? (rc.toFloat() / 100.0) : 0.0;
            drawProgressRing(dc, x, y, r, pct, C_BLUE);
            dc.setColor((rc != null) ? _cSecondary : C_GRAY, C_NONE);
            dc.drawText(x, y, bFont, (rc != null) ? (rc.toString() + "%") : "--",
                        Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        } else if (bid == CircConfig.CB_MOON) {
            var mp = CircTactical.moonIllumPct();
            drawProgressRing(dc, x, y, r, mp.toFloat() / 100.0, 0xFFF6A0);
            dc.setColor(_cSecondary, C_NONE);
            dc.drawText(x, y, bFont, mp.toString() + "%",
                        Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        }
    }

    private function drawProgressRing(dc as Dc, x as Number, y as Number, r as Number,
                                      pct as Float, col as Number) as Void {
        ring(dc, x, y, r, C_TRACK, 4);
        if (pct >= 1.0) {
            ring(dc, x, y, r, col, 4);
        } else if (pct > 0.0) {
            var deg = (360.0 * pct).toNumber();
            if (deg > 0) {
                dc.setPenWidth(4);
                dc.setColor(col, C_NONE);
                dc.drawArc(x, y, r, Graphics.ARC_CLOCKWISE, 90, (90 - deg + 360) % 360);
                dc.setPenWidth(1);
            }
        }
    }

    private function ring(dc as Dc, x as Number, y as Number, r as Number,
                          color as Number, pen as Number) as Void {
        dc.setPenWidth(pen);
        dc.setColor(color, C_NONE);
        dc.drawCircle(x, y, r);
        dc.setPenWidth(1);
    }

    private function drawBluetoothGlyph(dc as Dc, x as Number, y as Number, color as Number) as Void {
        dc.setPenWidth(2);
        dc.setColor(color, C_NONE);
        dc.drawLine(x, y - 9, x, y + 9);
        dc.drawLine(x, y - 9, x + 5, y - 4);
        dc.drawLine(x + 5, y - 4, x - 5, y + 4);
        dc.drawLine(x, y + 9, x + 5, y + 4);
        dc.drawLine(x + 5, y + 4, x - 5, y - 4);
        dc.setPenWidth(1);
    }

    private function drawSpeakerGlyph(dc as Dc, x as Number, y as Number, muted as Boolean) as Void {
        dc.setColor(muted ? _cAccent : C_GRAY, C_NONE);
        dc.fillRectangle(x - 8, y - 3, 5, 7);
        dc.fillPolygon([[x - 3, y - 3], [x + 4, y - 8], [x + 4, y + 8], [x - 3, y + 4]]);
        if (muted) {
            dc.setPenWidth(2);
            dc.drawLine(x - 10, y + 10, x + 10, y - 10);
            dc.setPenWidth(1);
        }
    }

    private function drawRunnerGlyph(dc as Dc, x as Number, y as Number, color as Number) as Void {
        dc.setColor(color, C_NONE);
        dc.setPenWidth(2);
        dc.fillCircle(x + 2, y - 8, 3);
        dc.drawLine(x + 1, y - 4, x - 2, y + 3);
        dc.drawLine(x + 1, y - 4, x + 7, y - 1);
        dc.drawLine(x - 2, y + 3, x + 3, y + 6);
        dc.drawLine(x + 3, y + 6, x + 1, y + 11);
        dc.drawLine(x - 2, y + 3, x - 7, y + 8);
        dc.setPenWidth(1);
    }

    // ---- center time: big primary hour | vertical divider | minutes + optional seconds ----
    private function drawTime(dc as Dc) as Void {
        var t = timeStrings();
        var hourFont = (_fHour != null) ? _fHour : Graphics.FONT_NUMBER_HOT;
        var minFont  = (_fMin  != null) ? _fMin  : Graphics.FONT_NUMBER_MEDIUM;
        var secFont  = (_fSec  != null) ? _fSec  : Graphics.FONT_SMALL;
        var showSec  = CircConfig.getBool("showSec", true);

        dc.setColor(_cPrimary, C_NONE);
        dc.drawText(sc(dc, 180), sc(dc, 194), hourFont, t[0],
                    Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER);

        // Crisp vertical accent divider between hour and minutes
        dc.setColor(_cAccent, C_NONE);
        dc.fillRoundedRectangle(sc(dc, 189), sc(dc, 148), sc(dc, 4), sc(dc, 92), sc(dc, 2));

        var minCx = sc(dc, 238);
        if (showSec) {
            dc.setColor(_cSecondary, C_NONE);
            dc.drawText(minCx, sc(dc, 168), minFont, t[1],
                        Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

            dc.setColor(_cSub, C_NONE);
            dc.drawText(minCx, sc(dc, 222), secFont,
                        System.getClockTime().sec.format("%02d"),
                        Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        } else {
            dc.setColor(_cSecondary, C_NONE);
            dc.drawText(minCx, sc(dc, 194), minFont, t[1],
                        Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        }
    }

    // ---- date card on the right: dark-slate pill with vertical accent stripe + moon ----
    private function drawDateBox(dc as Dc) as Void {
        var now = Gregorian.info(Time.now(), Time.FORMAT_MEDIUM);
        var bx = sc(dc, 286);
        var by = sc(dc, 138);
        var bw = sc(dc, 88);
        var bh = sc(dc, 114);
        var dateFont = (_fDate != null) ? _fDate : Graphics.FONT_SMALL;

        dc.setColor(C_CARD, C_NONE);
        dc.fillRoundedRectangle(bx, by, bw, bh, sc(dc, 16));

        // Left vertical accent stripe
        dc.setColor(_cPrimary, C_NONE);
        dc.fillRoundedRectangle(bx, by + sc(dc, 14), sc(dc, 4), bh - sc(dc, 28), sc(dc, 2));

        var midX = bx + bw / 2 + sc(dc, 2);
        dc.setColor(_cSecondary, C_NONE);
        dc.drawText(midX, sc(dc, 161), dateFont,
                    now.day_of_week.toString().toUpper(),
                    Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.setColor(_cAccent, C_NONE);
        dc.drawText(midX - sc(dc, 15), sc(dc, 195), dateFont,
                    now.day.format("%d"),
                    Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.setColor(_cSecondary, C_NONE);
        dc.drawText(midX, sc(dc, 229), dateFont,
                    now.month.toString().toUpper(),
                    Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        drawMoon(dc, midX + sc(dc, 18), sc(dc, 195), sc(dc, 12));
    }

    // moon phase from the date: 0 = new, 0.5 = full
    private function drawMoon(dc as Dc, x as Number, y as Number, r as Number) as Void {
        var p = CircTactical.moonPhase();
        var k = Math.cos(2.0d * Math.PI * p);

        dc.setColor(0x282828, C_NONE);
        dc.fillCircle(x, y, r);

        dc.setColor(0xFFF6A0, C_NONE);
        for (var dy = -r; dy <= r; dy++) {
            var radSq = r * r - dy * dy;
            if (radSq < 0) {
                continue;
            }
            var half = Math.sqrt(radSq);
            var xa = 0.0d;
            var xb = 0.0d;
            if (p < 0.5d) {
                xa = k * half;
                xb = half;
            } else {
                xa = -half;
                xb = -k * half;
            }
            dc.drawLine(x + xa.toNumber(), y + dy, x + xb.toNumber(), y + dy);
        }
        dc.setColor(0xB0B0B0, C_NONE);
        dc.drawCircle(x, y, r);
    }

    // ---- bottom telemetry dock: side-by-side HR + Battery inside sleek dark pill ----
    private function drawBottom(dc as Dc) as Void {
        var dataFont = (_fData != null) ? _fData : Graphics.FONT_SMALL;
        var dy = sc(dc, 314);

        // Dark pill container + thin center divider
        dc.setColor(C_CARD, C_NONE);
        dc.fillRoundedRectangle(sc(dc, 108), sc(dc, 294), sc(dc, 174), sc(dc, 40), sc(dc, 20));
        dc.setColor(C_TRACK, C_NONE);
        dc.fillRectangle(sc(dc, 194), sc(dc, 302), sc(dc, 2), sc(dc, 24));

        // Left half: heart + HR
        var hx = sc(dc, 130);
        dc.setColor(_cAccent, C_NONE);
        dc.fillCircle(hx - sc(dc, 4), dy - sc(dc, 3), sc(dc, 5));
        dc.fillCircle(hx + sc(dc, 4), dy - sc(dc, 3), sc(dc, 5));
        dc.fillPolygon([
            [hx - sc(dc, 9), dy - sc(dc, 1)],
            [hx + sc(dc, 9), dy - sc(dc, 1)],
            [hx, dy + sc(dc, 10)]
        ]);
        dc.setColor(_cSecondary, C_NONE);
        dc.drawText(sc(dc, 147), dy, dataFont, heartRateStr(),
                    Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);

        // Right half: bolt + battery %
        var bx = sc(dc, 211);
        var bat = System.getSystemStats().battery;
        var col = C_GREEN;
        if (bat < 15) {
            col = 0xFF3030;
        } else if (bat < 35) {
            col = 0xFFE600;
        }
        dc.setColor(col, C_NONE);
        dc.fillPolygon([
            [bx + sc(dc, 4), dy - sc(dc, 10)],
            [bx - sc(dc, 5), dy + sc(dc, 1)],
            [bx, dy + sc(dc, 1)],
            [bx - sc(dc, 3), dy + sc(dc, 10)],
            [bx + sc(dc, 6), dy - sc(dc, 2)],
            [bx + sc(dc, 1), dy - sc(dc, 2)]
        ]);
        dc.setColor(_cSecondary, C_NONE);
        dc.drawText(sc(dc, 224), dy, dataFont, bat.toNumber().toString() + "%",
                    Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    private function heartRateStr() as String {
        var hr = null;
        var ai = Activity.getActivityInfo();
        if (ai != null && (ai has :currentHeartRate)) {
            hr = ai.currentHeartRate;
        }
        if (hr == null) {
            var it = ActivityMonitor.getHeartRateHistory(1, true);
            var s = it.next();
            if (s != null && s.heartRate != ActivityMonitor.INVALID_HR_SAMPLE) {
                hr = s.heartRate;
            }
        }
        return (hr != null) ? hr.toString() : "--";
    }
}
