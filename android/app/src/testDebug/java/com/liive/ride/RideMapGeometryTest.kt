package com.liive.ride

import com.liive.ride.ui.MapSvgViewport
import com.liive.ride.ui.RideMapGeometry
import org.junit.Assert.assertEquals
import org.junit.Test

class RideMapGeometryTest {
    @Test
    fun overlayCentersMatchTheReferenceWhileRoadsStillCropToFill() {
        val width = 402f
        val height = 874f
        val destination = RideMapGeometry.markerPoint(RideMapGeometry.Destination, width, height)
        val transfer = RideMapGeometry.markerPoint(RideMapGeometry.Transfer, width, height)

        assertEquals(250f, destination.x, 0.1f)
        assertEquals(195f, destination.y, 0.2f)
        assertEquals(150f, transfer.x, 0.1f)
        assertEquals(378f, transfer.y, 0.2f)
        val roads = MapSvgViewport(width, height)
        assertEquals(258.87f, roads.point(RideMapGeometry.Destination).x, 0.1f)
    }

    @Test
    fun overlayUsesBothDimensionsOnNarrowPhones() {
        val transfer = RideMapGeometry.markerPoint(RideMapGeometry.Transfer, 360f, 800f)
        assertEquals(134.33f, transfer.x, 0.1f)
        assertEquals(345.95f, transfer.y, 0.1f)
    }
}
