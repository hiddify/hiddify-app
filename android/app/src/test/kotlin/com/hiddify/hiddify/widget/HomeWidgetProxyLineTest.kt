package com.hiddify.hiddify.widget

import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Test

/** #2833: the bar and the 2x2 say when an auto group picked the server. */
class HomeWidgetProxyLineTest {
    private fun state(json: String, status: String = "on") = WidgetState(JSONObject(json), status, "", null)

    @Test
    fun `a manual pick shows the server`() {
        val s = state("""{"profile":"P","proxy":"DE Static","flag":"🇩🇪"}""")
        assertEquals("🇩🇪 DE Static", HomeWidget.compactProxyLine(s, WidgetSize.Tiny))
        assertEquals("🇩🇪 DE Static", HomeWidget.compactProxyLine(s, WidgetSize.Small))
    }

    @Test
    fun `a server an auto group picked comes after the group`() {
        val s = state("""{"profile":"P","proxy":"DE Static","flag":"🇩🇪","group":"Fastest"}""")
        assertEquals("Fastest · 🇩🇪 DE Static", HomeWidget.compactProxyLine(s, WidgetSize.Tiny))
        assertEquals("Fastest · 🇩🇪 DE Static", HomeWidget.compactProxyLine(s, WidgetSize.Small))
    }

    @Test
    fun `while disconnected the group alone, not the last connection's server`() {
        val s = state("""{"profile":"P","proxy":"DE Static","flag":"🇩🇪","group":"Fastest","proxyStale":true}""", "off")
        assertEquals("Fastest", HomeWidget.compactProxyLine(s, WidgetSize.Tiny))
        assertEquals("Fastest", HomeWidget.compactProxyLine(s, WidgetSize.Small))
    }

    @Test
    fun `a manual pick of the last connection stays while disconnected`() {
        val s = state("""{"profile":"P","proxy":"DE Static","proxyStale":true}""", "off")
        assertEquals("DE Static", HomeWidget.compactProxyLine(s, WidgetSize.Tiny))
    }

    @Test
    fun `no proxy: the profile on the bar, nothing on the 2x2`() {
        val s = state("""{"profile":"P"}""", "off")
        assertEquals("P", HomeWidget.compactProxyLine(s, WidgetSize.Tiny))
        assertEquals("", HomeWidget.compactProxyLine(s, WidgetSize.Small))
    }
}
