package tr.com.sarasecurity.sarafamily

import android.content.Context
import android.media.AudioAttributes
import android.os.Build
import android.os.VibrationAttributes
import android.os.VibrationEffect
import android.os.VibrationEffect.Composition.PRIMITIVE_CLICK
import android.os.VibrationEffect.Composition.PRIMITIVE_QUICK_RISE
import android.os.VibrationEffect.Composition.PRIMITIVE_TICK
import android.os.Vibrator
import android.os.VibratorManager

/**
 * Uygulamanın titreşim dili. Titreşim motoru iyi telefonlarda ince vuruşlar,
 * ötekilerde aynı ritmin sade hali çalınır. Telefonun dokunma titreşimi ayarına uyar.
 */
class Titresim(context: Context) {
    private val motor: Vibrator = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
        context.getSystemService(VibratorManager::class.java).defaultVibrator
    } else {
        @Suppress("DEPRECATION")
        context.getSystemService(Vibrator::class.java)
    }

    /** Vuruş: önceki vuruştan sonra beklenen süre (ms), güç (0-1) ve türü. */
    private class V(val bekle: Int, val guc: Float, val tur: Char = 'v')

    private val ritimler = mapOf(
        // Seçim, sayfa değiştirme
        "tik" to listOf(V(0, .4f, 't')),
        // Düğme
        "dokun" to listOf(V(0, .6f)),
        // Anahtar açılınca yükselir, kapanınca alçalır
        "ac" to listOf(V(0, .3f, 't'), V(45, .8f)),
        "kapat" to listOf(V(0, .6f), V(45, .25f, 't')),
        // Tamamlanan iş
        "basari" to listOf(V(0, .5f), V(90, 1f)),
        // Görev, aileye katılma: yükselen akış ve iki vuruş
        "kutlama" to listOf(V(0, .3f, 't'), V(50, .45f, 't'), V(50, .6f, 't'), V(50, .9f, 'y'), V(110, 1f), V(130, .7f)),
        // Telefonlar yan yana: kalp atışı
        "bulusma" to listOf(V(0, .7f, 'y'), V(80, 1f), V(140, .6f), V(420, .9f), V(140, .5f)),
        "hata" to listOf(V(0, .9f), V(70, .9f), V(70, .5f)),
    )

    fun cal(ad: String) {
        val vuruslar = ritimler[ad] ?: return
        if (!motor.hasVibrator()) return
        val etki = ince(vuruslar) ?: sade(vuruslar)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            motor.vibrate(etki, VibrationAttributes.createForUsage(VibrationAttributes.USAGE_TOUCH))
        } else {
            @Suppress("DEPRECATION")
            motor.vibrate(
                etki,
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ASSISTANCE_SONIFICATION)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build(),
            )
        }
    }

    private fun ince(vuruslar: List<V>): VibrationEffect? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R ||
            !motor.areAllPrimitivesSupported(PRIMITIVE_CLICK, PRIMITIVE_TICK, PRIMITIVE_QUICK_RISE)
        ) {
            return null
        }
        val beste = VibrationEffect.startComposition()
        for (v in vuruslar) {
            val tur = when (v.tur) {
                't' -> PRIMITIVE_TICK
                'y' -> PRIMITIVE_QUICK_RISE
                else -> PRIMITIVE_CLICK
            }
            beste.addPrimitive(tur, v.guc, v.bekle)
        }
        return beste.compose()
    }

    private fun sade(vuruslar: List<V>): VibrationEffect {
        val sureler = mutableListOf<Long>()
        val gucler = mutableListOf<Int>()
        for (v in vuruslar) {
            sureler += v.bekle.toLong()
            gucler += 0
            sureler += when (v.tur) {
                't' -> 12L
                'y' -> 40L
                else -> 22L
            }
            gucler += (v.guc * 255).toInt().coerceIn(1, 255)
        }
        return if (motor.hasAmplitudeControl()) {
            VibrationEffect.createWaveform(sureler.toLongArray(), gucler.toIntArray(), -1)
        } else {
            VibrationEffect.createWaveform(sureler.toLongArray(), -1)
        }
    }
}
