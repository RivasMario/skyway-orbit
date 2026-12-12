import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class CircApp extends Application.AppBase {

    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() as [Views] or [Views, InputDelegates] {
        CircConfig.clearCache();
        return [ new CircView() ];
    }

    function getSettingsView() as [Views] or [Views, InputDelegates] or Null {
        CircConfig.clearCache();
        return [ new CircSettingsMenu(), new CircSettingsDelegate() ];
    }

    function onSettingsChanged() as Void {
        CircConfig.syncFromProperties();
        WatchUi.requestUpdate();
    }
}
