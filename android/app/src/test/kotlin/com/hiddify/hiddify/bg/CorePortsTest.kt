package com.hiddify.hiddify.bg

import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import java.io.File
import java.net.InetAddress
import java.net.ServerSocket

/** Another copy of Hiddify, in the work profile, holds this one's port (hiddify-app#3025). */
class CorePortsTest {
    @get:Rule
    val dir = TemporaryFolder()

    private fun listen() = ServerSocket(0, 1, InetAddress.getByName("127.0.0.1"))

    @Test
    fun `the saved port is kept while it is free`() {
        val free = listen().use { it.localPort }
        assertEquals(free, CorePorts.pick(free))
    }

    @Test
    fun `a taken port gives the usual one, and a free one when that is taken too`() {
        listen().use { saved ->
            val free = listen().use { it.localPort }
            assertEquals(free, CorePorts.pick(saved.localPort, usual = free))
            listen().use { usual ->
                val port = CorePorts.pick(saved.localPort, usual = usual.localPort)
                assertNotEquals(saved.localPort, port)
                assertNotEquals(usual.localPort, port)
                assertTrue(CorePorts.isFree(port))
            }
        }
    }

    @Test
    fun `the app's own port stays in the file`() {
        val file = File(dir.root, CorePorts.FILE)
        file.writeText("""{"front":40001,"frontPid":7,"back":17079}""")
        CorePorts.save(dir.root, 40002)
        val ports = JSONObject(file.readText())
        assertEquals(40001, ports.getInt("front"))
        assertEquals(7, ports.getInt("frontPid"))
        assertEquals(40002, ports.getInt("back"))
    }

    @Test
    fun `a missing or broken file is written`() {
        CorePorts.save(dir.root, 40002)
        val file = File(dir.root, CorePorts.FILE)
        assertEquals(40002, JSONObject(file.readText()).getInt("back"))
        file.writeText("{")
        CorePorts.save(dir.root, 40003)
        assertEquals(40003, JSONObject(file.readText()).getInt("back"))
    }
}
