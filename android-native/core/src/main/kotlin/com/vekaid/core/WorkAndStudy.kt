package com.vekaid.core

import java.net.URI
import java.time.LocalDate

data class Mission(
    val id: String,
    val title: String,
    val outcome: String = "",
    val evidence: String = "",
    val done: Boolean = false,
) {
    init {
        require(id.isNotBlank() && title.isNotBlank() && title.length <= 200)
        require(outcome.length <= 4000 && evidence.length <= 4000)
    }
}

data class Review(val day: LocalDate, val interval: Int) {
    init { require(interval in 0..30) }
}

data class Journal(
    val missions: List<Mission> = emptyList(),
    val reviews: Map<Int, Review> = emptyMap(),
) {
    init {
        require(missions.size <= 1000 && missions.distinctBy { it.id }.size == missions.size)
        require(reviews.keys.all { it in 0..9999 })
    }

    fun save(mission: Mission): Journal = copy(
        missions = if (missions.none { it.id == mission.id }) missions + mission
        else missions.map { if (it.id == mission.id) mission else it },
    )

    fun answer(id: Int, correct: Boolean, today: LocalDate): Journal {
        val previous = reviews[id]
        val interval = when {
            !correct -> 0
            previous == null || previous.interval == 0 -> 1
            previous.day == today -> previous.interval
            else -> (2 * previous.interval).coerceAtMost(30)
        }
        return copy(reviews = reviews + (id to Review(today, interval)))
    }

    fun queue(ids: List<Int>, today: LocalDate, limit: Int): List<Int> =
        ids.distinct().sortedBy { id -> reviews[id]?.let { it.day.plusDays(it.interval.toLong()) } ?: today }
            .take(limit)
}

fun publicSource(url: String): Boolean {
    val parsed = runCatching { URI(url) }.getOrNull() ?: return false
    val host = parsed.host?.lowercase() ?: return false
    val suffix = host.substringAfterLast('.', "")
    return url.length <= 2048 && parsed.scheme == "https" && parsed.rawUserInfo == null &&
        parsed.port in listOf(-1, 443) && suffix.matches(Regex("[a-z][a-z0-9-]*")) &&
        suffix !in setOf("localhost", "local", "lan", "home", "internal", "test", "example", "invalid", "onion")
}
