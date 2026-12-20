package com.hiddify.hiddify.bg

import android.app.Service
import com.hiddify.hiddify.constant.Status
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class StartCommandTest {
    @Test
    fun `a running service is sticky, so Android starts it again after ending the process`() {
        assertEquals(Service.START_STICKY, StartCommand.RUNNING)
    }

    @Test
    fun `a service that does not run on is not started again`() {
        assertEquals(Service.START_NOT_STICKY, StartCommand.NOT_RUNNING)
    }

    @Test
    fun `Android's restart of a connected service starts it`() {
        assertFalse(StartCommand.isUnwantedRestart(systemRestart = true, startedByUser = true))
    }

    @Test
    fun `Android's restart of a service the user stopped runs nothing`() {
        assertTrue(StartCommand.isUnwantedRestart(systemRestart = true, startedByUser = false))
    }

    @Test
    fun `a start from the app, a tile or always-on is never an unwanted restart`() {
        assertFalse(StartCommand.isUnwantedRestart(systemRestart = false, startedByUser = false))
        assertFalse(StartCommand.isUnwantedRestart(systemRestart = false, startedByUser = true))
    }

    @Test
    fun `Android's restart while the kill switch blocked puts the block up again`() {
        assertTrue(StartCommand.restoresBlock(systemRestart = true, startedByUser = false, blocked = true, killSwitch = true))
    }

    @Test
    fun `no block comes back without a block, without the kill switch, or on a start of the app`() {
        assertFalse(StartCommand.restoresBlock(systemRestart = true, startedByUser = false, blocked = false, killSwitch = true))
        assertFalse(StartCommand.restoresBlock(systemRestart = true, startedByUser = false, blocked = true, killSwitch = false))
        assertFalse(StartCommand.restoresBlock(systemRestart = false, startedByUser = false, blocked = true, killSwitch = true))
        // a connected service is started again instead
        assertFalse(StartCommand.restoresBlock(systemRestart = true, startedByUser = true, blocked = true, killSwitch = true))
    }

    @Test
    fun `a start that came while a stop was closing the core is sticky`() {
        // it runs once the stop ends, and Android keeps only the last answer (hiddify-app#2937)
        assertEquals(Service.START_STICKY, StartCommand.forStart(Status.Stopping))
    }

    @Test
    fun `every start the service acts on is sticky`() {
        for (status in Status.values()) {
            assertEquals(status.name, Service.START_STICKY, StartCommand.forStart(status))
        }
    }
}
