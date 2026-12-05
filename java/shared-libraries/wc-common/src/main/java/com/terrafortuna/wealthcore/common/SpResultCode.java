/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.common;

/**
 * Stored-procedure result contract (WC-SP-002): 0000 ok, 1xxx business reject with the rule id
 * in the message, 8xxx technical.
 */
public record SpResultCode(String code, String message) {
    public SpResultCode {
        if (code == null || !code.matches("\\d{4}")) {
            throw new IllegalArgumentException("result code must be 4 digits: " + code);
        }
        message = message == null ? "" : message.strip();
    }

    public boolean ok() {
        return code.equals("0000");
    }

    public boolean businessReject() {
        return code.charAt(0) == '1';
    }

    public boolean technical() {
        return code.charAt(0) == '8';
    }

    /** Rule id at the start of a business-reject message, e.g. "ORD-BR-010 ACCOUNT ..." -> ORD-BR-010. */
    public String ruleId() {
        var m = java.util.regex.Pattern.compile("^([A-Z]{2,3}-[A-Z]{2,3}-\\d{3}|WC-[A-Z]+-\\d{3})").matcher(message);
        return m.find() ? m.group(1) : "";
    }
}
