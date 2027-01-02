// SPDX-License-Identifier: Apache-2.0
package online.prinako.zelomuro.probe

/**
 * Builds shell commands to launch and supervise Zelomuro's UID-2000 monitor daemon
 * from the installed APK via `app_process` (detached with `setsid`).
 */
object ProbeLaunch {
    private val packagePattern = Regex("[A-Za-z0-9_.]+")
    private const val LOG_ROTATE_BYTES = 262_144
    private const val RESTART_DELAY_SECONDS = 5
    private const val SHELL_CONTEXT = "u:r:shell:s0"

    fun startCommand(
        apkPath: String,
        packageName: String,
        configJson: String,
        stopWhenDeveloperOff: Boolean = true,
    ): String {
        require(packagePattern.matches(packageName)) { "invalid package name" }
        val dir = ProbeProtocol.dataDirectory(packageName)
        val log = "$dir/probe.log"
        val shellContext = "case \"\$(cat /proc/self/attr/current 2>/dev/null)\" in $SHELL_CONTEXT*) ;; " +
            "*) echo -n $SHELL_CONTEXT 2>/dev/null >/proc/self/attr/current || true ;; esac; " +
            "exec </dev/null >>$log 2>&1; "
        val developerGuard = if (stopWhenDeveloperOff) {
            "[ \"\$(settings get global development_settings_enabled 2>/dev/null)\" != 0 ] || break; "
        } else {
            ""
        }
        val supervisor = shellContext +
            "while :; do " +
            "app_process /system/bin --nice-name=${ProbeProtocol.PROCESS_NAME} ${ProbeProtocol.MAIN_CLASS} " +
            "$packageName ${ProbeProtocol.VERSION} \"\$CLASSPATH\"; " +
            "rc=\$?; echo \"\$(date +%s) supervisor: exited rc=\$rc\"; " +
            "[ \$rc -eq 0 ] && break; " +
            "sleep $RESTART_DELAY_SECONDS; " +
            "[ -f \"\$CLASSPATH\" ] || break; " +
            developerGuard +
            "done"

        return buildString {
            append("export CLASSPATH=${quote(apkPath)}; ")
            append("umask 077; mkdir -p $dir && chmod 700 $dir || exit 1; ")
            append("config_tmp=\$(mktemp $dir/.launch-config.XXXXXX) || exit 1; ")
            append("printf '%s' ${quote(configJson)} > \"\$config_tmp\" && mv -f \"\$config_tmp\" $dir/config.json || exit 1; ")
            append("[ -f $log ] && [ \"\$(wc -c <$log 2>/dev/null || echo 0)\" -gt $LOG_ROTATE_BYTES ] && mv -f $log $log.1; ")
            append("(setsid sh -c ${quote(supervisor)} </dev/null >>$log 2>&1 &); ")
            append("i=0; until pidof ${ProbeProtocol.PROCESS_NAME} >/dev/null 2>&1; do ")
            append("[ \$i -lt 50 ] || { tail -n 20 $log 2>/dev/null; exit 2; }; sleep 0.1; i=\$((i+1)); done; exit 0")
        }
    }

    fun stopCommand(packageName: String): String {
        require(packagePattern.matches(packageName)) { "invalid package name" }
        val dir = ProbeProtocol.dataDirectory(packageName)
        return "pkill -f ${quote(ProbeProtocol.PROCESS_NAME)} 2>/dev/null || true; rm -f $dir/reoffer"
    }

    fun reofferCommand(packageName: String): String {
        require(packagePattern.matches(packageName)) { "invalid package name" }
        val dir = ProbeProtocol.dataDirectory(packageName)
        return "touch $dir/reoffer"
    }

    fun quote(value: String): String = "'" + value.replace("'", "'\\''") + "'"
}
