package com.hiddify.hiddify.bg

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class DefaultNetworkMonitorTest {
    private val updates = mutableListOf<Pair<String, Int>>()
    private val sleeps = mutableListOf<Long>()

    private fun push(
        nameOf: () -> String? = { "wlan0" },
        indexOf: (String) -> Int?,
    ) = DefaultNetworkMonitor.pushDefaultInterface(
        nameOf = nameOf,
        indexOf = indexOf,
        sleep = { sleeps += it },
        update = { name, index -> updates += name to index },
    )

    @Test
    fun `a known interface is pushed once, without waiting`() {
        assertTrue(push { 7 })
        assertEquals(listOf("wlan0" to 7), updates)
        assertEquals(emptyList<Long>(), sleeps)
    }

    @Test
    fun `an interface not up yet is looked up again, then pushed once`() {
        var calls = 0
        assertTrue(push {
            calls++
            if (calls < 3) throw NullPointerException("not up yet") else 4
        })
        assertEquals(listOf("wlan0" to 4), updates)
        assertEquals(listOf(100L, 100L), sleeps)
    }

    @Test
    fun `an interface that never comes up is not pushed`() {
        assertFalse(push { null })
        assertEquals(emptyList<Pair<String, Int>>(), updates)
        assertEquals(10, sleeps.size)
    }

    @Test
    fun `a network without link properties yet is looked up again, then pushed once`() {
        var calls = 0
        assertTrue(push(nameOf = { if (++calls < 3) null else "wlan0" }) { 7 })
        assertEquals(listOf("wlan0" to 7), updates)
        assertEquals(listOf(100L, 100L), sleeps)
    }
}
