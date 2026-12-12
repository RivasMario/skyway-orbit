import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class CircApp extends Application.AppBase {

    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() as [Views] or [Views, InputDelegates] {
        return [ new CircView() ];
    }

    function getSettingsView() as [Views] or [Views, InputDelegates] or Null {
        return [ new CircSettingsMenu(), new CircSettingsDelegate() ];
    }

    function onSettingsChanged() as Void {
        WatchUi.requestUpdate();
    }
}
