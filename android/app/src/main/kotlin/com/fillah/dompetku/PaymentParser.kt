package com.fillah.dompetku

/// Hasil parse satu notifikasi pembayaran. Teks mentah tidak pernah disimpan.
data class ParsedPayment(
    val source: String,
    val amount: Long,
    val merchant: String?,
    val isExpense: Boolean,
)

/// Salinan Kotlin dari `NotificationParser` (Dart) supaya notifikasi bisa
/// diurai di layanan tanpa menunggu app dibuka. Tanpa dependensi Android.
/// Jaga agar aturannya sama dengan versi Dart.
object PaymentParser {
    private val otp = Regex(
        "\\botp\\b|kode verifikasi|jangan bagikan|verification code",
    )
    private val promo = Regex("promo|diskon|cashback\\s+\\d|voucher|flash sale")
    private val amountPattern = Regex(
        "(?:Rp\\.?|IDR)\\s?([0-9]{1,3}(?:[.,][0-9]{3})+|[0-9]+)",
        RegexOption.IGNORE_CASE,
    )
    private val expenseWords = Regex(
        "(bayar|pembayaran|paid|payment (?:to|of|successful)|sent|kirim|keluar|debit|belanja|pembelian|purchase|transfer|qris|tarik tunai|penarikan)",
    )
    private val incomeWords = Regex(
        "(terima|menerima|diterima|received|masuk|kredit|credited|dikreditkan|kiriman|mendapat|dapat rp|transfer dari|dikirim(?:kan)? (?:oleh|dari))",
    )
    private val recipientWord = Regex("\\bpenerima\\w*")
    private val merchantPattern = Regex(
        "\\b(?:ke|at|to)\\s+(?!rekening\\b|akun\\b|kartu\\b|nomor\\b|no\\b|account\\b|your\\b|you\\b)([A-Za-z][A-Za-z0-9 .&\\-]{2,29})",
        RegexOption.IGNORE_CASE,
    )
    private val merchantCut = Regex(
        "\\s+(?:pada|sebesar|senilai|tanggal|dengan|dari|on|for|from)\\b",
        RegexOption.IGNORE_CASE,
    )

    fun parse(appId: String, text: String): ParsedPayment? {
        val lower = text.lowercase()
        if (otp.containsMatchIn(lower)) return null
        if (promo.containsMatchIn(lower)) return null

        val source = sourceName(appId) ?: return null

        val amountMatch = amountPattern.findAll(text)
            .firstOrNull { !isBalance(text, it.range.first) } ?: return null
        val amount = amountMatch.groupValues[1].replace(Regex("[.,]"), "").toLongOrNull()
        if (amount == null || amount <= 0) return null

        // "Penerima" (nama tujuan) bukan tanda uang masuk; buang sebelum dicocokkan.
        val words = recipientWord.replace(lower, " ")
        val isIncome = incomeWords.containsMatchIn(words)
        val isExpense = !isIncome && expenseWords.containsMatchIn(words)
        if (!isExpense && !isIncome) return null

        return ParsedPayment(source, amount, merchant(text), isExpense)
    }

    /// Nominal yang didahului kata saldo/sisa bukan nominal transaksi.
    private fun isBalance(text: String, start: Int): Boolean {
        val before = text.substring(if (start < 14) 0 else start - 14, start).lowercase()
        return before.contains("saldo") || before.contains("sisa")
    }

    private fun sourceName(appId: String): String? = when (appId) {
        "id.co.bca.mobile" -> "BCA mobile"
        "com.gojek.gopay", "com.gojek.app" -> "GoPay"
        "com.shopee.id" -> "ShopeePay"
        "id.dana" -> "DANA"
        "id.co.bri.brimo" -> "BRImo"
        "com.jago.digitalBanking" -> "Jago"
        "ovo.id" -> "OVO"
        "com.telkom.mwallet" -> "LinkAja"
        "id.bmri.livin" -> "Livin' by Mandiri"
        "src.com.bni" -> "BNI Mobile"
        "com.bsm.activity2" -> "BSI Mobile"
        "com.bcadigital.blu" -> "blu by BCA"
        "id.co.bankbkemobile.digitalbank" -> "SeaBank"
        "com.btpn.dc" -> "Jenius"
        else -> null
    }

    private fun merchant(text: String): String? {
        val raw = merchantPattern.find(text)?.groupValues?.get(1) ?: return null
        val name = merchantCut.split(raw).first().trim()
        return if (name.length < 3) null else name
    }
}
