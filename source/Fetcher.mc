import Toybox.Communications;
import Toybox.Lang;
import Toybox.PersistedContent;

// Schedule download. First request JSON; if the watch could not parse it
// (older firmware rejects a top-level JSON array), retry as plain text.
// Result: callback.invoke(code, res), where res is {"o","d","q"} or null.
(:background)
class Fetcher {
    var _cb;
    var _queue;
    var _url;

    function initialize(callback) {
        _cb = callback;
        _queue = Settings.queue();
        _url = Settings.url();
    }

    function start() {
        Communications.makeWebRequest(_url, {"queue" => _queue}, {
            :method => Communications.HTTP_REQUEST_METHOD_GET,
            :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON
        }, method(:onJson));
    }

    function onJson(code as Number, data as Null or Dictionary or String or ByteArray or PersistedContent.Iterator) as Void {
        if (code == 200) {
            var res = Schedule.fromJson(data, _queue);
            if (res != null) {
                res["q"] = _queue;
                _cb.invoke(code, res);
                return;
            }
        }
        if (code == 200 || code == -400 || code == -401) {
            Communications.makeWebRequest(_url, {"queue" => _queue}, {
                :method => Communications.HTTP_REQUEST_METHOD_GET,
                :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_TEXT_PLAIN
            }, method(:onText));
            return;
        }
        _cb.invoke(code, null);
    }

    function onText(code as Number, data as Null or Dictionary or String or ByteArray or PersistedContent.Iterator) as Void {
        if (code == 200 && data instanceof Lang.String) {
            var res = Schedule.fromText(data, _queue);
            if (res != null) {
                res["q"] = _queue;
                _cb.invoke(code, res);
                return;
            }
            code = -1000;
        }
        _cb.invoke(code, null);
    }
}
