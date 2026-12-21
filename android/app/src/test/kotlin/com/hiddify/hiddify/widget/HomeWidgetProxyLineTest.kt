package com.hiddify.hiddify.widget

import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Test

/** #2833: the 2x2 says when an auto group picked the server. */
class HomeWidgetProxyLineTest {
    private fun state(json: String, status: String = "on") = WidgetState(JSONObject(json), status, "", null)

    @Test
    fun `a manual pick shows the server`() {
        val s = state("""{"profile":"P","proxy":"DE Static","flag":"🇩🇪"}""")
        assertEquals("🇩🇪 DE Static", HomeWidget.compactProxyLine(s))
    }

    @Test
    fun `a server an auto group picked comes after the group`() {
        val s = state("""{"profile":"P","proxy":"DE Static","flag":"🇩🇪","group":"Fastest"}""")
        assertEquals("Fastest · 🇩🇪 DE Static", HomeWidget.compactProxyLine(s))
    }

    @Test
    fun `while disconnected no proxy, not the last connection's`() {
        val s = state("""{"profile":"P","proxy":"DE Static","flag":"🇩🇪","group":"Fastest","insecure":true}""", "off")
        assertEquals("", HomeWidget.compactProxyLine(s))
        assertEquals(null, s.proxy)
        assertEquals(false, s.insecure)
    }

    @Test
    fun `no proxy, nothing`() {
        val s = state("""{"profile":"P"}""", "off")
        assertEquals("", HomeWidget.compactProxyLine(s))
    }
}
