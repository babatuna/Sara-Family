package tr.com.sarasecurity.sarafamily

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Açık sürüm: yalnızca arayüzün ihtiyaç duyduğu basit köprüler.
 * Ekran süresi, konum, Sara Connect ve Google girişi bu sürümde yoktur.
 */
class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val ileti = flutterEngine.dartExecutor.binaryMessenger
        val depo = GuvenliDepo(applicationContext)
        MethodChannel(ileti, "sara/guvenli_depo").setMethodCallHandler { cagri, sonuc ->
            try {
                when (cagri.method) {
                    "oku" -> sonuc.success(depo.oku())
                    "yaz" -> {
                        depo.yaz(cagri.arguments as String?)
                        sonuc.success(null)
                    }
                    else -> sonuc.notImplemented()
                }
            } catch (e: Exception) {
                sonuc.error("depo", e.javaClass.simpleName, null)
            }
        }
        MethodChannel(ileti, "sara/tercihler").setMethodCallHandler { cagri, sonuc ->
            val tercihler = Tercihler(applicationContext)
            when (cagri.method) {
                "oku" -> sonuc.success(tercihler.oku())
                "yaz" -> {
                    tercihler.yaz(cagri.argument<String>("ad")!!, cagri.argument<String>("deger")!!)
                    sonuc.success(null)
                }
                else -> sonuc.notImplemented()
            }
        }
        MethodChannel(ileti, "sara/titresim").setMethodCallHandler { cagri, sonuc ->
            Titresim(applicationContext).cal(cagri.method)
            sonuc.success(null)
        }
        MethodChannel(ileti, "sara/paylas").setMethodCallHandler { cagri, sonuc ->
            val metin = cagri.arguments as? String
            if (cagri.method != "metin" || metin == null) {
                sonuc.notImplemented()
                return@setMethodCallHandler
            }
            startActivity(Intent.createChooser(Intent(Intent.ACTION_SEND).setType("text/plain").putExtra(Intent.EXTRA_TEXT, metin), null))
            sonuc.success(null)
        }
    }
}
