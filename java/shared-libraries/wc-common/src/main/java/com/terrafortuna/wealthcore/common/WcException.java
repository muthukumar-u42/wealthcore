/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.common;

/** Base of the error contract: business rejects (1xxx) vs technical failures (8xxx). */
public sealed class WcException extends RuntimeException permits WcException.BusinessRule, WcException.Technical {
    private final SpResultCode result;

    protected WcException(SpResultCode result) {
        super(result.code() + " " + result.message());
        this.result = result;
    }

    public SpResultCode result() {
        return result;
    }

    /** 1xxx: the mainframe rejected the request under a business rule. Never retried. */
    public static final class BusinessRule extends WcException {
        public BusinessRule(SpResultCode r) {
            super(r);
        }

        public String ruleId() {
            return result().ruleId();
        }
    }

    /** 8xxx: technical failure. Retriable with the same request id (JV-SP-02). */
    public static final class Technical extends WcException {
        public Technical(SpResultCode r) {
            super(r);
        }
    }

    public static void raiseIfFailed(SpResultCode r) {
        if (r.businessReject()) {
            throw new BusinessRule(r);
        }
        if (!r.ok()) {
            throw new Technical(r);
        }
    }
}
