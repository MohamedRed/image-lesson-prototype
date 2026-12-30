package com.liive.ride

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class RidePreviewStatesTest {
    @Test
    fun poolReferencesFollowTheEightScreens() = with(RidePreviewStates) {
        val screens = listOf(destination, options, matching, compact, expanded, payment, receipt, sos)
        assertEquals(
            listOf(
                RidePhase.Destination, RidePhase.Options, RidePhase.Matching, RidePhase.Enroute,
                RidePhase.Enroute, RidePhase.Complete, RidePhase.Complete, RidePhase.Enroute
            ),
            screens.map { it.phase }
        )
        screens.drop(1).forEach {
            assertEquals("Union Square", it.config.destinationName)
            assertEquals(RideTier.Pool, it.config.tier)
            assertFalse(it.config.femaleOnly)
            assertFalse(it.config.childSeat)
        }
        assertTrue(compact.carProgress < 0.5f && expanded.carProgress > 0.5f)
        assertEquals(0, payment.rating)
        assertEquals(listOf(receipt), screens.filter { it.paid })
        assertEquals(listOf(sos), screens.filter { it.sosPresented })
    }
}
