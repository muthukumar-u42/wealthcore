/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spclient;

import com.terrafortuna.wealthcore.common.SpResultCode;
import com.terrafortuna.wealthcore.common.WcException;
import java.math.BigDecimal;
import java.sql.CallableStatement;
import java.sql.Types;
import java.util.Set;
import org.springframework.jdbc.core.JdbcTemplate;

/**
 * Wrapper for the CSH stored procedures: CSHSP001 balance inquiry, CSHSP002 available to withdraw, CSHSP003 wire
 * request (maker) and CSHSP005 wire approval (checker) for CSH-BR-031/032 (GS-31), CSHSP004 corporate-action cash
 * posting (CPA-BR-050/051) and CSHSP006 cash activity.
 * Same retry contract as {@link OrderSpClient} (JV-SP-02: 8xxx retried with the same request id, at most 3 times).
 */
public class CashSpClient {
    /** CSHSP002 codes that are a withdrawal decision rather than a failure. */
    static final Set<String> DECISIONS = Set.of("0000", "1422", "1423");
    private final JdbcTemplate jdbc;
    private final String schema;

    public CashSpClient(JdbcTemplate jdbc, String schema) {
        this.jdbc = jdbc;
        this.schema = schema;
    }

    /** CSHSP001. asOf YYYYMMDD or null for the latest balance. 1404 when the account does not exist. */
    public CashBalance balances(String requestId, String accountNo, String asOf) {
        return OrderSpClient.withRetry(() -> balancesOnce(requestId, accountNo, asOf), CashBalance::result);
    }

    /** CSHSP002. Returns the decision for 0000/1422/1423; throws on 1404, 1400 and technical failures. */
    public WithdrawalCheck availableToWithdraw(String requestId, String accountNo, BigDecimal amount) {
        WithdrawalCheck last = null;
        for (int attempt = 1; attempt <= OrderSpClient.MAX_ATTEMPTS; attempt++) {
            last = withdrawOnce(requestId, accountNo, amount);
            if (!last.result().technical()) {
                break;
            }
        }
        if (!DECISIONS.contains(last.result().code())) {
            WcException.raiseIfFailed(last.result());
        }
        return last;
    }

    public CashBalance balancesOnce(String requestId, String accountNo, String asOf) {
        String sql = "CALL " + schema + ".cshsp001(?,?,?,?,?,?,?,?,?,?,?,?,?)";
        return jdbc.execute(sql, (CallableStatement cs) -> {
            cs.setString(1, requestId);
            cs.setString(2, accountNo);
            cs.setString(3, asOf == null ? "" : asOf);
            for (int i = 4; i <= 13; i++) {
                int t = (i >= 5 && i <= 11) ? Types.NUMERIC : Types.CHAR;
                cs.setNull(i, t);
                cs.registerOutParameter(i, t);
            }
            cs.execute();
            return new CashBalance(accountNo, trim(cs.getString(4)), cs.getBigDecimal(5), cs.getBigDecimal(6),
                    cs.getBigDecimal(7), cs.getBigDecimal(8), cs.getBigDecimal(9), cs.getBigDecimal(10),
                    cs.getBigDecimal(11), new SpResultCode(trim(cs.getString(12)), trim(cs.getString(13))));
        });
    }

    public WithdrawalCheck withdrawOnce(String requestId, String accountNo, BigDecimal amount) {
        String sql = "CALL " + schema + ".cshsp002(?,?,?,?,?,?,?,?)";
        BigDecimal req = amount == null ? BigDecimal.ZERO : amount;
        return jdbc.execute(sql, (CallableStatement cs) -> {
            cs.setString(1, requestId);
            cs.setString(2, accountNo);
            cs.setBigDecimal(3, req);
            cs.setNull(4, Types.NUMERIC);
            cs.registerOutParameter(4, Types.NUMERIC);
            for (int i = 5; i <= 8; i++) {
                cs.setNull(i, Types.CHAR);
                cs.registerOutParameter(i, Types.CHAR);
            }
            cs.execute();
            return new WithdrawalCheck(accountNo, req, cs.getBigDecimal(4), "Y".equals(trim(cs.getString(5))),
                    trim(cs.getString(6)), new SpResultCode(trim(cs.getString(7)), trim(cs.getString(8))));
        });
    }

    /**
     * CSHSP003. beneAdded YYYYMMDD (blank = unknown, which forces a call-back). Throws BusinessRule on 1400, 1404,
     * 1422, 1423 and 1032 (third-party wire without an LOA); a repeat with the same request id returns the same wire.
     */
    public WireRequest requestWire(String requestId, String accountNo, BigDecimal amount, String beneficiaryId,
            String beneAdded, boolean thirdParty, String loaRef, String maker) {
        WireRequest w = OrderSpClient.withRetry(() -> requestWireOnce(requestId, accountNo, amount, beneficiaryId,
                beneAdded, thirdParty, loaRef, maker), WireRequest::result);
        WcException.raiseIfFailed(w.result());
        return w;
    }

    /** CSHSP005. Throws BusinessRule on 1030 (maker = checker), 1033 (call-back missing), 1404 and 1409. */
    public WireApproval approveWire(String requestId, String wireId, String checker, boolean callbackDone) {
        WireApproval a = OrderSpClient.withRetry(() -> approveWireOnce(requestId, wireId, checker, callbackDone),
                WireApproval::result);
        WcException.raiseIfFailed(a.result());
        return a;
    }

    public WireRequest requestWireOnce(String requestId, String accountNo, BigDecimal amount, String beneficiaryId,
            String beneAdded, boolean thirdParty, String loaRef, String maker) {
        String sql = "CALL " + schema + ".cshsp003(?,?,?,?,?,?,?,?,?,?,?,?,?,?)";
        return jdbc.execute(sql, (CallableStatement cs) -> {
            cs.setString(1, requestId);
            cs.setString(2, accountNo);
            cs.setBigDecimal(3, amount == null ? BigDecimal.ZERO : amount);
            cs.setString(4, beneficiaryId == null ? "" : beneficiaryId);
            cs.setString(5, beneAdded == null ? "" : beneAdded);
            cs.setString(6, thirdParty ? "Y" : "N");
            cs.setString(7, loaRef == null ? "" : loaRef);
            cs.setString(8, maker == null ? "" : maker);
            for (int i = 9; i <= 14; i++) {
                cs.setNull(i, Types.CHAR);
                cs.registerOutParameter(i, Types.CHAR);
            }
            cs.execute();
            String n = trim(cs.getString(12));
            return new WireRequest(trim(cs.getString(9)), trim(cs.getString(10)), "Y".equals(trim(cs.getString(11))),
                    n.isEmpty() ? 0 : Integer.parseInt(n),
                    new SpResultCode(trim(cs.getString(13)), trim(cs.getString(14))));
        });
    }

    public WireApproval approveWireOnce(String requestId, String wireId, String checker, boolean callbackDone) {
        String sql = "CALL " + schema + ".cshsp005(?,?,?,?,?,?,?)";
        return jdbc.execute(sql, (CallableStatement cs) -> {
            cs.setString(1, requestId);
            cs.setString(2, wireId);
            cs.setString(3, checker == null ? "" : checker);
            cs.setString(4, callbackDone ? "Y" : "N");
            for (int i = 5; i <= 7; i++) {
                cs.setNull(i, Types.CHAR);
                cs.registerOutParameter(i, Types.CHAR);
            }
            cs.execute();
            return new WireApproval(wireId, trim(cs.getString(5)),
                    new SpResultCode(trim(cs.getString(6)), trim(cs.getString(7))));
        });
    }

    /**
     * CSHSP004. valueDate YYYYMMDD or blank for the event pay date; moveType blank for CDIV (also CILC, RDMP, MRGC,
     * SPNC). Throws BusinessRule on 1400, 1404, 1409 (amount differs from the entitlement or already posted) and
     * 1451 (entitlement HELD-SHORT, CPA-BR-051).
     */
    public CaCashPosting postCaCash(String requestId, String accountNo, String eventId, BigDecimal amount,
            String valueDate, String moveType) {
        CaCashPosting p = OrderSpClient.withRetry(() -> postCaCashOnce(requestId, accountNo, eventId, amount,
                valueDate, moveType), CaCashPosting::result);
        WcException.raiseIfFailed(p.result());
        return p;
    }

    public CaCashPosting postCaCashOnce(String requestId, String accountNo, String eventId, BigDecimal amount,
            String valueDate, String moveType) {
        String sql = "CALL " + schema + ".cshsp004(?,?,?,?,?,?,?,?,?,?,?)";
        return jdbc.execute(sql, (CallableStatement cs) -> {
            cs.setString(1, requestId);
            cs.setString(2, accountNo);
            cs.setString(3, eventId == null ? "" : eventId);
            cs.setBigDecimal(4, amount == null ? BigDecimal.ZERO : amount);
            cs.setString(5, valueDate == null ? "" : valueDate);
            cs.setString(6, moveType == null ? "" : moveType);
            cs.setNull(7, Types.CHAR);
            cs.registerOutParameter(7, Types.CHAR);
            for (int i = 8; i <= 9; i++) {
                cs.setNull(i, Types.NUMERIC);
                cs.registerOutParameter(i, Types.NUMERIC);
            }
            for (int i = 10; i <= 11; i++) {
                cs.setNull(i, Types.CHAR);
                cs.registerOutParameter(i, Types.CHAR);
            }
            cs.execute();
            BigDecimal cash = cs.getBigDecimal(8);
            BigDecimal avail = cs.getBigDecimal(9);
            return new CaCashPosting(trim(cs.getString(7)), cash == null ? BigDecimal.ZERO : cash,
                    avail == null ? BigDecimal.ZERO : avail,
                    new SpResultCode(trim(cs.getString(10)), trim(cs.getString(11))));
        });
    }

    /**
     * CSHSP006 cash activity. Dates YYYYMMDD or null; {@code afterKey} null for the first page; {@code pageSize}
     * 0 = 20, max 20. Throws BusinessRule on 1400 (bad filter) and 1404 (unknown account).
     */
    public CashActivityPage activity(String requestId, String accountNo, String typeFilter, String fromDate,
            String toDate, String afterKey, int pageSize) {
        CashActivityPage p = OrderSpClient.withRetry(() -> activityOnce(requestId, accountNo, typeFilter, fromDate,
                toDate, afterKey, pageSize), CashActivityPage::result);
        WcException.raiseIfFailed(p.result());
        return p;
    }

    public CashActivityPage activityOnce(String requestId, String accountNo, String typeFilter, String fromDate,
            String toDate, String afterKey, int pageSize) {
        String sql = "CALL " + schema + ".cshsp006(?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)";
        return jdbc.execute(sql, (CallableStatement cs) -> {
            cs.setString(1, requestId);
            cs.setString(2, accountNo);
            cs.setString(3, typeFilter == null ? "" : typeFilter);
            cs.setString(4, fromDate == null ? "" : fromDate);
            cs.setString(5, toDate == null ? "" : toDate);
            cs.setString(6, afterKey == null ? "" : afterKey);
            cs.setBigDecimal(7, BigDecimal.valueOf(pageSize));
            for (int i = 8; i <= 17; i++) {
                int t = (i >= 8 && i <= 12) ? Types.NUMERIC : Types.CHAR;
                cs.setNull(i, t);
                cs.registerOutParameter(i, t);
            }
            cs.execute();
            BigDecimal n = cs.getBigDecimal(12);
            int count = n == null ? 0 : n.intValue();
            BigDecimal total = cs.getBigDecimal(8);
            return new CashActivityPage(total == null ? 0 : total.intValue(), nz(cs.getBigDecimal(9)),
                    nz(cs.getBigDecimal(10)), nz(cs.getBigDecimal(11)),
                    CashActivityPage.parse(cs.getString(15), count), "Y".equals(trim(cs.getString(13))),
                    trim(cs.getString(14)), new SpResultCode(trim(cs.getString(16)), trim(cs.getString(17))));
        });
    }

    private static BigDecimal nz(BigDecimal v) {
        return v == null ? BigDecimal.ZERO : v;
    }

    private static String trim(String s) {
        return s == null ? "" : s.strip();
    }
}
