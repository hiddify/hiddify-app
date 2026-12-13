package com.hiddify.hiddify.bg

import org.junit.Assert.assertEquals
import org.junit.Test

/** #2821: the notification names the core's own groups as the app does, not by their tags. */
class OutboundTextTest {
    private val names = mapOf(OutboundText.LOWEST to "Fastest", OutboundText.BALANCE to "Auto")
    private fun shown(current: String) = OutboundText.shown(current) { names[it] }

    @Test
    fun `the core's groups are shown by name`() {
        assertEquals("Fastest→🇮🇷 server", shown("lowest→🇮🇷 server"))
        assertEquals("Auto→🇮🇷 server", shown("balance→🇮🇷 server"))
        assertEquals("Auto", shown("balance"))
    }

    @Test
    fun `a server or a profile's own group keeps its name`() {
        assertEquals("my server", shown("my server"))
        assertEquals("my group→lowest", shown("my group→lowest"))
        assertEquals("lowest server→x", shown("lowest server→x"))
        assertEquals("", shown(""))
    }
}
