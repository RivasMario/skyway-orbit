import Toybox.Lang;
import Toybox.WatchUi;

class CircSettingsMenu extends WatchUi.Menu2 {

    function initialize() {
        Menu2.initialize({ :title => "Skyway Orbit" });

        addItem(new WatchUi.MenuItem("Color Theme", CircConfig.getThemeName(), :theme, null));
        addItem(new WatchUi.MenuItem("Rim 11h (Top-L)", CircConfig.getRimName("rim11", CircConfig.RF_MGRS), :rim11, null));
        addItem(new WatchUi.MenuItem("Rim 1h (Top-R)", CircConfig.getRimName("rim1", CircConfig.RF_LIGHT), :rim1, null));
        addItem(new WatchUi.MenuItem("Rim 9h (Left)", CircConfig.getRimName("rim9", CircConfig.RF_ZULU), :rim9, null));
        addItem(new WatchUi.MenuItem("Rim 7h (Bot-L)", CircConfig.getRimName("rim7", CircConfig.RF_GEO), :rim7, null));
        addItem(new WatchUi.MenuItem("Rim 5h (Bot-R)", CircConfig.getRimName("rim5", CircConfig.RF_MOON), :rim5, null));
        addItem(new WatchUi.MenuItem("Corner 10:30", CircConfig.getCornerName("cornerTL", CircConfig.CB_BT), :cornerTL, null));
        addItem(new WatchUi.MenuItem("Corner 1:30", CircConfig.getCornerName("cornerTR", CircConfig.CB_NOTIF), :cornerTR, null));
        addItem(new WatchUi.MenuItem("Corner 7:30", CircConfig.getCornerName("cornerBL", CircConfig.CB_BODY), :cornerBL, null));
        addItem(new WatchUi.MenuItem("Corner 4:30", CircConfig.getCornerName("cornerBR", CircConfig.CB_STEPS), :cornerBR, null));
        addItem(new WatchUi.ToggleMenuItem("Show Seconds", null, :showSec, CircConfig.getBool("showSec", true), null));
        addItem(new WatchUi.ToggleMenuItem("Red-Only AOD", "Night Vision Safe", :redAod, CircConfig.getBool("redAod", true), null));
    }
}

class CircSettingsDelegate extends WatchUi.Menu2InputDelegate {

    function initialize() {
        Menu2InputDelegate.initialize();
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var id = item.getId();
        if (id == :showSec && item instanceof WatchUi.ToggleMenuItem) {
            CircConfig.setVal("showSec", item.isEnabled());
            WatchUi.requestUpdate();
            return;
        }
        if (id == :redAod && item instanceof WatchUi.ToggleMenuItem) {
            CircConfig.setVal("redAod", item.isEnabled());
            WatchUi.requestUpdate();
            return;
        }
        var maxRf = CircConfig.RIM_NAMES.size() - 1;
        var maxCb = CircConfig.CORNER_NAMES.size() - 1;
        if (id == :theme) {
            pushPicker("Color Theme", "theme", CircConfig.THEME_NAMES,
                       CircConfig.getNum("theme", 1, CircConfig.THEMES.size() - 1), item);
        } else if (id == :rim11) {
            pushPicker("Rim 11h", "rim11", CircConfig.RIM_NAMES,
                       CircConfig.getNum("rim11", CircConfig.RF_MGRS, maxRf), item);
        } else if (id == :rim1) {
            pushPicker("Rim 1h", "rim1", CircConfig.RIM_NAMES,
                       CircConfig.getNum("rim1", CircConfig.RF_LIGHT, maxRf), item);
        } else if (id == :rim9) {
            pushPicker("Rim 9h", "rim9", CircConfig.RIM_NAMES,
                       CircConfig.getNum("rim9", CircConfig.RF_ZULU, maxRf), item);
        } else if (id == :rim7) {
            pushPicker("Rim 7h", "rim7", CircConfig.RIM_NAMES,
                       CircConfig.getNum("rim7", CircConfig.RF_GEO, maxRf), item);
        } else if (id == :rim5) {
            pushPicker("Rim 5h", "rim5", CircConfig.RIM_NAMES,
                       CircConfig.getNum("rim5", CircConfig.RF_MOON, maxRf), item);
        } else if (id == :cornerTL) {
            pushPicker("Corner 10:30", "cornerTL", CircConfig.CORNER_NAMES,
                       CircConfig.getNum("cornerTL", CircConfig.CB_BT, maxCb), item);
        } else if (id == :cornerTR) {
            pushPicker("Corner 1:30", "cornerTR", CircConfig.CORNER_NAMES,
                       CircConfig.getNum("cornerTR", CircConfig.CB_NOTIF, maxCb), item);
        } else if (id == :cornerBL) {
            pushPicker("Corner 7:30", "cornerBL", CircConfig.CORNER_NAMES,
                       CircConfig.getNum("cornerBL", CircConfig.CB_BODY, maxCb), item);
        } else if (id == :cornerBR) {
            pushPicker("Corner 4:30", "cornerBR", CircConfig.CORNER_NAMES,
                       CircConfig.getNum("cornerBR", CircConfig.CB_STEPS, maxCb), item);
        }
    }

    private function pushPicker(title as String, propKey as String, names as Array<String>,
                                current as Number, parentItem as WatchUi.MenuItem) as Void {
        var menu = new WatchUi.Menu2({ :title => title, :focus => current });
        for (var i = 0; i < names.size(); i++) {
            var sub = (i == current) ? "Active" : null;
            menu.addItem(new WatchUi.MenuItem(names[i], sub, i, null));
        }
        WatchUi.pushView(menu, new CircPickerDelegate(propKey, names, parentItem), WatchUi.SLIDE_LEFT);
    }

    function onBack() as Void {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}

class CircPickerDelegate extends WatchUi.Menu2InputDelegate {

    private var _propKey as String;
    private var _names as Array<String>;
    private var _parentItem as WatchUi.MenuItem;

    function initialize(propKey as String, names as Array<String>, parentItem as WatchUi.MenuItem) {
        Menu2InputDelegate.initialize();
        _propKey = propKey;
        _names = names;
        _parentItem = parentItem;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var id = item.getId();
        if (id instanceof Number) {
            CircConfig.setVal(_propKey, id);
            if (id >= 0 && id < _names.size()) {
                _parentItem.setSubLabel(_names[id]);
            }
            WatchUi.requestUpdate();
        }
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }

    function onBack() as Void {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}
