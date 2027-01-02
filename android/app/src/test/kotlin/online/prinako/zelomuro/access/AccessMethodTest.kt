package online.prinako.zelomuro.access

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class AccessMethodTest {
    @Test
    fun mapsIdsAndRootCapability() {
        assertEquals(AccessMethod.WIRELESS, AccessMethod.fromId("wireless"))
        assertEquals(AccessMethod.NETWORK, AccessMethod.fromId("network"))
        assertEquals(AccessMethod.SHIZUKU, AccessMethod.fromId("shizuku"))
        assertEquals(AccessMethod.ROOT, AccessMethod.fromId("root"))
        assertEquals(AccessMethod.WIRELESS, AccessMethod.fromId("unknown"))

        assertTrue(AccessMethod.ROOT.canUseRoot)
        assertFalse(AccessMethod.WIRELESS.canUseRoot)
        assertFalse(AccessMethod.NETWORK.canUseRoot)
        assertFalse(AccessMethod.SHIZUKU.canUseRoot)
    }
}
