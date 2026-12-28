package com.vekaid.core

import java.math.BigDecimal
import java.math.RoundingMode

/**
 * Same plans as iOS. Prices always come from the store (Play Billing / StoreKit); the saving is
 * computed from them, never written.
 */
object SubscriptionCatalog {
    const val MONTHLY = "com.vekaid.app.premium.monthly"
    const val YEARLY = "com.vekaid.app.premium.yearly"
    val identifiers = listOf(MONTHLY, YEARLY)

    fun yearlySavingsPercent(monthly: BigDecimal, yearly: BigDecimal): Int? {
        val twelve = monthly.multiply(BigDecimal(12))
        if (monthly.signum() <= 0 || yearly.signum() <= 0 || yearly >= twelve) return null
        val percent = twelve.subtract(yearly).multiply(BigDecimal(100)).divide(twelve, 0, RoundingMode.DOWN).toInt()
        return percent.takeIf { it > 0 }
    }
}
