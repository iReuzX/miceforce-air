package {
import flash.desktop.NativeApplication;
import flash.desktop.SystemIdleMode;
import flash.display.*;
import flash.events.*;
import flash.net.*;
import flash.system.*;
import flash.text.*;
import flash.ui.*;
import flash.utils.*;

/* El stub mide 800x600 y usa SHOW_ALL: el juego ve un escenario de 800x600 (igual que en PC). */
[SWF(width="800", height="600", frameRate="60", backgroundColor="#000000")]
public class Main extends Sprite {

    // ================= CONFIGURACION =================
    private static const GAME_URL:String = "https://miceforce.click/game.swf";
    // true  = descarga el SWF y lo carga en el sandbox de la app
    // false = lo carga directo desde la URL (si el juego valida el dominio / sitelock)
    private static const USE_BYTES:Boolean = true;
    private static const QUALITY:String = StageQuality.MEDIUM;   // LOW si aun va lento

    // Zoom del juego: 1.00 = normal, 1.10 = 10% mas grande, 1.20 = 20%...
    private static const ZOOM:Number = 1.10;
    // Horizontal siempre centrado. Vertical: 0 = pegado arriba (no tapa la barra superior),
    // 0.5 = centrado, 1 = pegado abajo
    private static const ANCHOR_Y:Number = 0;
    // ==================================================

    private var gameLayer:Sprite = new Sprite();
    private var msg:TextField;
    private var loader:Loader;
    private var urlLoader:URLLoader;
    private var canRetry:Boolean = false;

    public function Main() {
        if (stage) init(); else addEventListener(Event.ADDED_TO_STAGE, init);
    }

    private function init(e:Event = null):void {
        removeEventListener(Event.ADDED_TO_STAGE, init);
        stage.scaleMode = StageScaleMode.SHOW_ALL;
        stage.align = "";
        stage.quality = QUALITY;
        Multitouch.inputMode = MultitouchInputMode.TOUCH_POINT;
        try { NativeApplication.nativeApplication.systemIdleMode = SystemIdleMode.KEEP_AWAKE; } catch (x:Error) {}
        NativeApplication.nativeApplication.addEventListener(KeyboardEvent.KEY_DOWN, onNativeKey);

        // zoom centrado en horizontal
        gameLayer.scaleX = gameLayer.scaleY = ZOOM;
        gameLayer.x = (800 - 800 * ZOOM) / 2;
        gameLayer.y = (600 - 600 * ZOOM) * ANCHOR_Y;
        addChild(gameLayer);

        buildMsg();
        stage.addEventListener(TouchEvent.TOUCH_BEGIN, onTouch);
        stage.addEventListener(Event.ENTER_FRAME, enforce);
        loadGame();
    }

    // El juego no puede cambiar el modo de escala
    private function enforce(e:Event):void {
        if (stage.scaleMode != StageScaleMode.SHOW_ALL) stage.scaleMode = StageScaleMode.SHOW_ALL;
        if (stage.align != "") stage.align = "";
    }

    private function onNativeKey(e:KeyboardEvent):void {
        if (e.keyCode == Keyboard.BACK) e.preventDefault();   // evita cerrar la app sin querer
    }

    private function onTouch(e:TouchEvent):void {
        if (canRetry) loadGame();
    }

    // ---------------- Carga del juego ----------------
    private function buildMsg():void {
        msg = new TextField();
        msg.defaultTextFormat = new TextFormat("_sans", 26, 0xFFFFFF, true, false, false, null, null, TextFormatAlign.CENTER);
        msg.x = 50; msg.y = 260; msg.width = 700; msg.height = 120;
        msg.multiline = true; msg.wordWrap = true; msg.selectable = false; msg.mouseEnabled = false;
        addChild(msg);
    }

    private function setMsg(t:String, retry:Boolean = false):void {
        msg.text = t; msg.visible = true; canRetry = retry;
    }

    private function loadGame():void {
        setMsg("Cargando juego…");
        if (loader) {
            try { loader.unloadAndStop(); } catch (x:Error) {}
            if (loader.parent) loader.parent.removeChild(loader);
            loader = null;
        }
        var req:URLRequest = new URLRequest(GAME_URL);
        try { req.useCache = false; req.cacheResponse = false; } catch (x:Error) {}

        if (USE_BYTES) {
            urlLoader = new URLLoader();
            urlLoader.dataFormat = URLLoaderDataFormat.BINARY;
            urlLoader.addEventListener(ProgressEvent.PROGRESS, onProgress);
            urlLoader.addEventListener(Event.COMPLETE, onBytes);
            urlLoader.addEventListener(IOErrorEvent.IO_ERROR, onFail);
            urlLoader.addEventListener(SecurityErrorEvent.SECURITY_ERROR, onFail);
            urlLoader.load(req);
        } else {
            try { Security.allowDomain("*"); } catch (x:Error) {}
            loader = newLoader();
            loader.load(req, new LoaderContext(false, null, null));
        }
    }

    private function newLoader():Loader {
        var l:Loader = new Loader();
        l.contentLoaderInfo.addEventListener(Event.COMPLETE, onLoaded);
        l.contentLoaderInfo.addEventListener(IOErrorEvent.IO_ERROR, onFail);
        l.contentLoaderInfo.addEventListener(SecurityErrorEvent.SECURITY_ERROR, onFail);
        l.uncaughtErrorEvents.addEventListener(UncaughtErrorEvent.UNCAUGHT_ERROR, onUncaught);
        return l;
    }

    private function onProgress(e:ProgressEvent):void {
        if (e.bytesTotal > 0) msg.text = "Cargando juego… " + int(100 * e.bytesLoaded / e.bytesTotal) + "%";
    }

    private function onBytes(e:Event):void {
        var ctx:LoaderContext = new LoaderContext(false, new ApplicationDomain(ApplicationDomain.currentDomain));
        ctx.allowCodeImport = true;
        loader = newLoader();
        loader.loadBytes(urlLoader.data as ByteArray, ctx);
    }

    private function onLoaded(e:Event):void {
        gameLayer.addChild(loader);
        msg.visible = false; canRetry = false;
    }

    private function onFail(e:Event):void {
        setMsg("No se pudo cargar el juego.\nToca la pantalla para reintentar.", true);
    }

    private function onUncaught(e:UncaughtErrorEvent):void { e.preventDefault(); }
}
}
