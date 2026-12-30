package online.prinako.zelomuro.firewall

/**
 * Pure-Kotlin serializer/deserializer for persisted firewall state stored in
 * the AES-256-GCM encrypted vault (`firewall.enc`).
 *
 * Avoids `org.json` so JVM unit tests run without Android stubs, and avoids
 * brittle regex patterns incompatible with Android's ICU regex engine.
 */
object FirewallStateSerializer {
    data class PersistedFirewallState(
        val rules: List<PolicyEngine.BoundRule>,
        val trackerBlockingEnabled: Boolean,
        val flowLoggingEnabled: Boolean,
        val allowedDomainOverrides: List<String>,
    )

    private const val SCHEMA_VERSION = 1

    fun serialize(state: PersistedFirewallState): String {
        val sb = StringBuilder(256)
        sb.append("{\"schemaVersion\":").append(SCHEMA_VERSION)
        sb.append(",\"trackerBlockingEnabled\":").append(state.trackerBlockingEnabled)
        sb.append(",\"flowLoggingEnabled\":").append(state.flowLoggingEnabled)
        sb.append(",\"allowedDomainOverrides\":[")
        state.allowedDomainOverrides.forEachIndexed { idx, domain ->
            if (idx > 0) sb.append(',')
            appendJsonString(sb, domain.trim().lowercase().trimEnd('.'))
        }
        sb.append("],\"rules\":[")
        state.rules.forEachIndexed { idx, rule ->
            if (idx > 0) sb.append(',')
            sb.append("{\"packageName\":")
            appendJsonString(sb, rule.packageName)
            sb.append(",\"action\":")
            appendJsonString(sb, rule.action.name)
            sb.append(",\"uid\":")
            sb.append(rule.uid?.toString() ?: "null")
            sb.append(",\"firstInstallTime\":")
            sb.append(rule.firstInstallTime?.toString() ?: "null")
            sb.append('}')
        }
        sb.append("]}")
        return sb.toString()
    }

    fun deserialize(raw: String): PersistedFirewallState? {
        return try {
            val parser = JsonReader(raw)
            val root = parser.readObject() ?: return null
            parser.skipWhitespace()
            if (!parser.isAtEnd()) return null

            val version = (root["schemaVersion"] as? Number)?.toInt() ?: return null
            if (version != SCHEMA_VERSION) return null

            val trackerEnabled = root["trackerBlockingEnabled"] as? Boolean ?: return null
            val flowLogging = root["flowLoggingEnabled"] as? Boolean ?: return null

            val rawOverrides = root["allowedDomainOverrides"] as? List<*> ?: return null
            val overrides = rawOverrides.mapNotNull { item ->
                val s = (item as? String)?.trim()?.lowercase()?.trimEnd('.')
                if (s.isNullOrEmpty()) null else s
            }

            val rawRules = root["rules"] as? List<*> ?: return null
            val rules = ArrayList<PolicyEngine.BoundRule>(rawRules.size)
            for (item in rawRules) {
                val obj = item as? Map<*, *> ?: return null
                val pkg = (obj["packageName"] as? String)?.trim() ?: return null
                if (pkg.isEmpty()) return null
                val actionStr = obj["action"] as? String ?: return null
                val action = when (actionStr) {
                    PolicyEngine.DecisionAction.BLOCK.name -> PolicyEngine.DecisionAction.BLOCK
                    PolicyEngine.DecisionAction.ALLOW.name -> PolicyEngine.DecisionAction.ALLOW
                    else -> return null
                }
                val uid = when (val v = obj["uid"]) {
                    null -> null
                    is Number -> v.toInt()
                    else -> return null
                }
                val firstInstallTime = when (val v = obj["firstInstallTime"]) {
                    null -> null
                    is Number -> v.toLong()
                    else -> return null
                }
                rules.add(
                    PolicyEngine.BoundRule(
                        packageName = pkg,
                        action = action,
                        uid = uid,
                        firstInstallTime = firstInstallTime,
                    ),
                )
            }

            PersistedFirewallState(
                rules = rules,
                trackerBlockingEnabled = trackerEnabled,
                flowLoggingEnabled = flowLogging,
                allowedDomainOverrides = overrides,
            )
        } catch (_: Throwable) {
            null
        }
    }

    private fun appendJsonString(sb: StringBuilder, value: String) {
        sb.append('"')
        for (ch in value) {
            when (ch) {
                '"' -> sb.append("\\\"")
                '\\' -> sb.append("\\\\")
                '\b' -> sb.append("\\b")
                '\u000C' -> sb.append("\\f")
                '\n' -> sb.append("\\n")
                '\r' -> sb.append("\\r")
                '\t' -> sb.append("\\t")
                else -> if (ch.code < 0x20) {
                    sb.append("\\u%04x".format(ch.code))
                } else {
                    sb.append(ch)
                }
            }
        }
        sb.append('"')
    }

    private class JsonReader(private val input: String) {
        private var pos = 0

        fun isAtEnd(): Boolean = pos >= input.length

        fun skipWhitespace() {
            while (pos < input.length && input[pos].isWhitespace()) {
                pos++
            }
        }

        private fun readValue(): Any? {
            skipWhitespace()
            if (isAtEnd()) throw IllegalArgumentException("Unexpected EOF")
            return when (input[pos]) {
                '{' -> readObject()
                '[' -> readArray()
                '"' -> readString()
                't' -> readLiteral("true", true)
                'f' -> readLiteral("false", false)
                'n' -> readLiteral("null", null)
                '-', in '0'..'9' -> readNumber()
                else -> throw IllegalArgumentException("Unexpected char at $pos")
            }
        }

        fun readObject(): Map<String, Any?>? {
            skipWhitespace()
            if (isAtEnd() || input[pos] != '{') return null
            pos++
            val map = LinkedHashMap<String, Any?>()
            skipWhitespace()
            if (!isAtEnd() && input[pos] == '}') {
                pos++
                return map
            }
            while (true) {
                skipWhitespace()
                val key = readString()
                skipWhitespace()
                if (isAtEnd() || input[pos] != ':') throw IllegalArgumentException("Expected ':'")
                pos++
                val value = readValue()
                map[key] = value
                skipWhitespace()
                if (isAtEnd()) throw IllegalArgumentException("Unterminated object")
                when (input[pos]) {
                    ',' -> pos++
                    '}' -> {
                        pos++
                        return map
                    }
                    else -> throw IllegalArgumentException("Expected ',' or '}'")
                }
            }
        }

        private fun readArray(): List<Any?> {
            pos++
            val list = ArrayList<Any?>()
            skipWhitespace()
            if (!isAtEnd() && input[pos] == ']') {
                pos++
                return list
            }
            while (true) {
                list.add(readValue())
                skipWhitespace()
                if (isAtEnd()) throw IllegalArgumentException("Unterminated array")
                when (input[pos]) {
                    ',' -> pos++
                    ']' -> {
                        pos++
                        return list
                    }
                    else -> throw IllegalArgumentException("Expected ',' or ']'")
                }
            }
        }

        private fun readString(): String {
            if (isAtEnd() || input[pos] != '"') throw IllegalArgumentException("Expected '\"'")
            pos++
            val sb = StringBuilder()
            while (pos < input.length) {
                val ch = input[pos++]
                if (ch == '"') return sb.toString()
                if (ch == '\\') {
                    if (isAtEnd()) throw IllegalArgumentException("Unterminated escape")
                    when (val esc = input[pos++]) {
                        '"', '\\', '/' -> sb.append(esc)
                        'b' -> sb.append('\b')
                        'f' -> sb.append('\u000C')
                        'n' -> sb.append('\n')
                        'r' -> sb.append('\r')
                        't' -> sb.append('\t')
                        'u' -> {
                            if (pos + 4 > input.length) {
                                throw IllegalArgumentException("Short unicode escape")
                            }
                            val hex = input.substring(pos, pos + 4)
                            sb.append(hex.toInt(16).toChar())
                            pos += 4
                        }
                        else -> throw IllegalArgumentException("Invalid escape")
                    }
                } else {
                    sb.append(ch)
                }
            }
            throw IllegalArgumentException("Unterminated string")
        }

        private fun <T> readLiteral(literal: String, value: T): T {
            if (!input.startsWith(literal, pos)) {
                throw IllegalArgumentException("Expected $literal")
            }
            pos += literal.length
            return value
        }

        private fun readNumber(): Long {
            val start = pos
            if (input[pos] == '-') pos++
            while (pos < input.length && input[pos] in '0'..'9') pos++
            return input.substring(start, pos).toLong()
        }
    }
}
