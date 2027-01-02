package online.prinako.zelomuro.probe

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class ProbeProtocolTest {
    @Test
    fun generatesUnique256BitTokensAndComparesConstantTime() {
        val a = ProbeProtocol.generateSessionToken()
        val b = ProbeProtocol.generateSessionToken()
        assertEquals(64, a.length)
        assertFalse(a == b)
        assertTrue(ProbeProtocol.constantTimeEquals(a, a))
        assertFalse(ProbeProtocol.constantTimeEquals(a, b))
        assertFalse(ProbeProtocol.constantTimeEquals(a, null))
    }

    @Test
    fun buildsQuotedLaunchAndStopCommands() {
        val start = ProbeLaunch.startCommand(
            apkPath = "/data/app/base.apk",
            packageName = "online.prinako.zelomuro",
            configJson = """{"ownerUid":10100}""",
        )
        assertTrue(start.contains("zelomuro_probe"))
        assertTrue(start.contains("online.prinako.zelomuro.probe.ProbeMain"))
        assertTrue(start.contains("u:r:shell:s0"))

        val stop = ProbeLaunch.stopCommand("online.prinako.zelomuro")
        assertTrue(stop.contains("pkill"))
    }

    @Test
    fun classifiesPackageFailureOutputs() {
        assertEquals(
            PackageChangeFailure.POLICY_BLOCKED,
            PackageChangeFailure.fromCommandOutput("Failure [DELETE_FAILED_DEVICE_POLICY_MANAGER]"),
        )
        assertEquals(
            PackageChangeFailure.PERMISSION_DENIED,
            PackageChangeFailure.fromCommandOutput("Failure [only root can delete system app for a particular user]"),
        )
        assertNull(PackageChangeFailure.uninstall(true, "Success", false))
        assertEquals(
            PackageChangeFailure.NOT_APPLIED,
            PackageChangeFailure.uninstall(false, "Failure [INTERNAL_ERROR]", true),
        )
    }
}
