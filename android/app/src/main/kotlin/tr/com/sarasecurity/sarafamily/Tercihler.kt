package tr.com.sarasecurity.sarafamily

import android.content.Context

/** Ayarlar sayfasındaki seçimler. Yalnızca bu telefonda durur. */
class Tercihler(context: Context) {
    private val kayit = context.getSharedPreferences("tercihler", Context.MODE_PRIVATE)

    fun oku(): Map<String, Any?> = kayit.all

    fun yaz(ad: String, deger: String) = kayit.edit().putString(ad, deger).apply()

    /** Kullanıcının kapattığı bildirim türleri. Yardım çağrısı ve koruma uyarısı kapatılamaz. */
    val kapaliBildirimler: Set<String>
        get() = (kayit.getString("kapali_bildirimler", null) ?: "").split(",").toSet() - setOf("", "imdat", "koruma")
}
