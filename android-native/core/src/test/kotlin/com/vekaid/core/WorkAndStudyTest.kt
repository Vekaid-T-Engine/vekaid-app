package com.vekaid.core

import java.time.LocalDate
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFailsWith
import kotlin.test.assertFalse
import kotlin.test.assertTrue

class WorkAndStudyTest {
    private val today = LocalDate.of(2026, 12, 28)

    @Test
    fun completionAndEditKeepEvidenceAndIdentity() {
        val task = Mission("1", "DNS", evidence = "lab")
        val created = Journal().save(task)
        val edited = created.save(task.copy(done = true)).save(task.copy(title = "DNS v2"))
        assertEquals(listOf(task.copy(title = "DNS v2")), edited.missions)
        assertFailsWith<IllegalArgumentException> { task.copy(title = "  ") }
        assertFailsWith<IllegalArgumentException> { task.copy(evidence = "x".repeat(4001)) }
        assertFailsWith<IllegalArgumentException> { Journal(listOf(task, task)) }
    }

    @Test
    fun oneReviewPerDayNoDuplicateAndDueBeforeFuture() {
        val studied = Journal().answer(42, true, today).answer(42, true, today)
        assertEquals(1, studied.reviews.getValue(42).interval)
        assertEquals(listOf(3, 42), studied.queue(listOf(42, 3, 42), today, 10))
        val next = studied.answer(42, true, today.plusDays(1))
        assertEquals(2, next.reviews.getValue(42).interval)
        assertEquals(0, next.answer(42, false, today.plusDays(1)).reviews.getValue(42).interval)
    }

    @Test
    fun originalSourceOnlyAcceptsPublicHttps() {
        assertTrue(publicSource("https://developer.android.com/guide"))
        listOf("https://127.0.0.1/", "http://example.org/", "https://a.local/", "https://[::1]",
            "https://user@domain.org", "https://site.org:123", "javascript:void(0)").forEach {
            assertFalse(publicSource(it), it)
        }
    }
}
