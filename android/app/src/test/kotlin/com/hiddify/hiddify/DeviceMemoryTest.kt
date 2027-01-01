package com.hiddify.hiddify

import com.hiddify.hiddify.utils.DeviceMemory
import org.junit.Assert.assertEquals
import org.junit.Test

class DeviceMemoryTest {
    private val mb = 1L shl 20

    @Test
    fun budgetIsAnEighthOfTheRam() {
        assertEquals(360 * mb, DeviceMemory.budget(2880 * mb))
        assertEquals(470 * mb, DeviceMemory.budget(3760 * mb))
    }

    @Test
    fun budgetStaysWithinItsBounds() {
        assertEquals(256 * mb, DeviceMemory.budget(960 * mb))
        assertEquals(256 * mb, DeviceMemory.budget(1900 * mb))
        assertEquals(640 * mb, DeviceMemory.budget(5600 * mb))
        assertEquals(640 * mb, DeviceMemory.budget(15000 * mb))
    }

    @Test
    fun unknownRamGivesNoBudget() = assertEquals(0L, DeviceMemory.budget(0))
}
