package tr.com.sarasecurity.sarafamily

import android.content.Context
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import java.security.GeneralSecurityException
import java.security.KeyStore
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

/** Oturum anahtarını, Keystore'daki AES anahtarıyla şifreleyip saklar. */
class GuvenliDepo(context: Context) {
    private val tercihler = context.getSharedPreferences("guvenli_depo", Context.MODE_PRIVATE)

    fun oku(): String? {
        val kayit = tercihler.getString(ALAN, null) ?: return null
        return try {
            val (iv, veri) = kayit.split(":").map { Base64.decode(it, Base64.NO_WRAP) }
            val sifreci = Cipher.getInstance(DONUSUM)
            sifreci.init(Cipher.DECRYPT_MODE, anahtar(), GCMParameterSpec(128, iv))
            String(sifreci.doFinal(veri), Charsets.UTF_8)
        } catch (e: GeneralSecurityException) {
            // Anahtar kaybolmuşsa kayıt işe yaramaz; kullanıcı yeniden giriş yapar.
            yaz(null)
            null
        }
    }

    fun yaz(deger: String?) {
        if (deger == null) {
            tercihler.edit().remove(ALAN).apply()
            return
        }
        val sifreci = Cipher.getInstance(DONUSUM)
        sifreci.init(Cipher.ENCRYPT_MODE, anahtar())
        val veri = sifreci.doFinal(deger.toByteArray(Charsets.UTF_8))
        val kayit = listOf(sifreci.iv, veri).joinToString(":") { Base64.encodeToString(it, Base64.NO_WRAP) }
        tercihler.edit().putString(ALAN, kayit).apply()
    }

    private fun anahtar(): SecretKey {
        val depo = KeyStore.getInstance(SAGLAYICI).apply { load(null) }
        (depo.getKey(AD, null) as? SecretKey)?.let { return it }
        val uretici = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, SAGLAYICI)
        uretici.init(
            KeyGenParameterSpec.Builder(AD, KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT)
                .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                .build(),
        )
        return uretici.generateKey()
    }

    private companion object {
        const val SAGLAYICI = "AndroidKeyStore"
        const val DONUSUM = "AES/GCM/NoPadding"
        const val AD = "sara_oturum"
        const val ALAN = "oturum"
    }
}
