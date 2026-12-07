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
 * Wrapper for the REF stored procedures: REFSP010 business-day calc, REFSP011 security lookup, REFSP012 price as
 * of, REFSP013 accrued interest, REFSP014 parameter read, REFSP015 CUSIP validate.
 * Same retry contract as {@link OrderSpClient} (JV-SP-02: 8xxx retried with the same request id, at most 3 times).
 */
public class RefSpClient {
    /** Lookup key types accepted by REFSP011. */
    public enum KeyType {
        SECURITY_ID("S"), CUSIP("C"), SYMBOL("Y");

        final String code;

        KeyType(String code) {
            this.code = code;
        }
    }

    /** REFSP015 codes that are a validation answer rather than a failure. */
    static final Set<String> CUSIP_ANSWERS = Set.of("0000", "1001", "1002");
    private final JdbcTemplate jdbc;
    private final String schema;

    public RefSpClient(JdbcTemplate jdbc, String schema) {
        this.jdbc = jdbc;
        this.schema = schema;
    }

    /** REFSP011. Throws BusinessRule on 1404 (not found) / 1001 (bad key type), Technical after retries. */
    public SecurityInfo lookup(String requestId, KeyType type, String value) {
        SecurityInfo s = OrderSpClient.withRetry(() -> lookupOnce(requestId, type, value), SecurityInfo::result);
        return s;
    }

    /** REFSP015. Returns the answer for 0000/1001/1002; throws on 1012 (bad character) and technical failures. */
    public CusipCheck validateCusip(String requestId, String cusip) {
        CusipCheck last = null;
        for (int attempt = 1; attempt <= OrderSpClient.MAX_ATTEMPTS; attempt++) {
            last = cusipOnce(requestId, cusip);
            if (!last.result().technical()) {
                break;
            }
        }
        if (!CUSIP_ANSWERS.contains(last.result().code())) {
            WcException.raiseIfFailed(last.result());
        }
        return last;
    }

    /** REFSP010 functions. */
    public enum DayFunction {
        ADD("ADD "), COUNT("CNT "), INFO("INFO");

        final String code;

        DayFunction(String code) {
            this.code = code;
        }
    }

    /**
     * REFSP010. {@code calendar} NYSE (default when blank) or SIFMA; dates yyyyMMdd. Throws BusinessRule on 1001
     * (bad function / calendar / date / range) and 1404 (outside the loaded calendar, REF-BR-013).
     */
    public BusinessDayCalc businessDays(String requestId, DayFunction fn, String calendar, String date, String date2,
            int days) {
        return OrderSpClient.withRetry(() -> businessDaysOnce(requestId, fn, calendar, date, date2, days),
                BusinessDayCalc::result);
    }

    public BusinessDayCalc businessDaysOnce(String requestId, DayFunction fn, String calendar, String date,
            String date2, int days) {
        String sql = "CALL " + schema + ".refsp010(?,?,?,?,?,?,?,?,?,?,?,?,?,?)";
        return jdbc.execute(sql, (CallableStatement cs) -> {
            cs.setString(1, requestId);
            cs.setString(2, fn.code);
            cs.setString(3, calendar == null ? "" : calendar);
            cs.setString(4, date == null ? "" : date);
            cs.setString(5, date2 == null ? "" : date2);
            cs.setBigDecimal(6, java.math.BigDecimal.valueOf(days));
            for (int i = 7; i <= 14; i++) {
                int t = i == 8 ? Types.NUMERIC : Types.CHAR;
                cs.setNull(i, t);
                cs.registerOutParameter(i, t);
            }
            cs.execute();
            return new BusinessDayCalc(trim(cs.getString(7)),
                    cs.getBigDecimal(8) == null ? 0 : cs.getBigDecimal(8).intValue(),
                    "Y".equals(trim(cs.getString(9))), "Y".equals(trim(cs.getString(10))),
                    "Y".equals(trim(cs.getString(11))), trim(cs.getString(12)),
                    new SpResultCode(trim(cs.getString(13)), trim(cs.getString(14))));
        });
    }

    /**
     * REFSP012. {@code asOf} yyyyMMdd (blank = today). Throws BusinessRule on 1001 (bad id / date) and 1404 (unknown
     * security, no price on or before the date, or only pending-review prices).
     */
    public PriceAsOf priceAsOf(String requestId, String securityId, String asOf) {
        return OrderSpClient.withRetry(() -> priceAsOfOnce(requestId, securityId, asOf), PriceAsOf::result);
    }

    public PriceAsOf priceAsOfOnce(String requestId, String securityId, String asOf) {
        String sql = "CALL " + schema + ".refsp012(?,?,?,?,?,?,?,?,?,?,?,?,?,?)";
        return jdbc.execute(sql, (CallableStatement cs) -> {
            cs.setString(1, requestId);
            cs.setString(2, securityId == null ? "" : securityId);
            cs.setString(3, asOf == null ? "" : asOf);
            for (int i = 4; i <= 14; i++) {
                int t = i == 4 || i == 7 || i == 11 ? Types.NUMERIC : Types.CHAR;
                cs.setNull(i, t);
                cs.registerOutParameter(i, t);
            }
            cs.execute();
            BigDecimal rank = cs.getBigDecimal(7);
            BigDecimal old = cs.getBigDecimal(11);
            return new PriceAsOf(securityId == null ? "" : securityId.strip().toUpperCase(), asOf == null ? "" : asOf,
                    cs.getBigDecimal(4), trim(cs.getString(5)), trim(cs.getString(6)),
                    rank == null ? 0 : rank.intValue(), trim(cs.getString(8)), trim(cs.getString(9)),
                    trim(cs.getString(10)), old == null ? 0 : old.intValue(), "Y".equals(trim(cs.getString(12))),
                    new SpResultCode(trim(cs.getString(13)), trim(cs.getString(14))));
        });
    }

    /**
     * REFSP013. {@code settleDate} yyyyMMdd, {@code face} &gt; 0. Throws BusinessRule on 1001 (bad input, settlement
     * before the dated date or on/after maturity) and 1404 (no bond terms).
     */
    public AccruedInterest accruedInterest(String requestId, String securityId, String settleDate, BigDecimal face) {
        return OrderSpClient.withRetry(() -> accruedInterestOnce(requestId, securityId, settleDate, face),
                AccruedInterest::result);
    }

    public AccruedInterest accruedInterestOnce(String requestId, String securityId, String settleDate,
            BigDecimal face) {
        String sql = "CALL " + schema + ".refsp013(?,?,?,?,?,?,?,?,?,?,?,?,?)";
        BigDecimal f = face == null ? BigDecimal.ZERO : face;
        return jdbc.execute(sql, (CallableStatement cs) -> {
            cs.setString(1, requestId);
            cs.setString(2, securityId == null ? "" : securityId);
            cs.setString(3, settleDate == null ? "" : settleDate);
            cs.setBigDecimal(4, f);
            for (int i = 5; i <= 13; i++) {
                int t = i <= 7 ? Types.NUMERIC : Types.CHAR;
                cs.setNull(i, t);
                cs.registerOutParameter(i, t);
            }
            cs.execute();
            BigDecimal days = cs.getBigDecimal(6);
            BigDecimal period = cs.getBigDecimal(7);
            return new AccruedInterest(securityId == null ? "" : securityId.strip().toUpperCase(),
                    settleDate == null ? "" : settleDate, f, cs.getBigDecimal(5),
                    days == null ? 0 : days.intValue(), period == null ? 0 : period.intValue(),
                    trim(cs.getString(8)), trim(cs.getString(9)), trim(cs.getString(10)), trim(cs.getString(11)),
                    new SpResultCode(trim(cs.getString(12)), trim(cs.getString(13))));
        });
    }

    /**
     * REFSP014. {@code asOf} yyyyMMdd (trade date for fees, business date for rates; blank = today). Throws
     * BusinessRule on 1001 (bad id / date), 1404 (unknown or no value effective) and 1409 (overlapping ranges).
     */
    public ParamValue parameter(String requestId, String paramId, String asOf) {
        return OrderSpClient.withRetry(() -> parameterOnce(requestId, paramId, asOf), ParamValue::result);
    }

    public ParamValue parameterOnce(String requestId, String paramId, String asOf) {
        String sql = "CALL " + schema + ".refsp014(?,?,?,?,?,?,?,?,?,?)";
        return jdbc.execute(sql, (CallableStatement cs) -> {
            cs.setString(1, requestId);
            cs.setString(2, paramId == null ? "" : paramId);
            cs.setString(3, asOf == null ? "" : asOf);
            for (int i = 4; i <= 10; i++) {
                int t = i == 4 ? Types.NUMERIC : Types.CHAR;
                cs.setNull(i, t);
                cs.registerOutParameter(i, t);
            }
            cs.execute();
            return new ParamValue(paramId == null ? "" : paramId.strip().toUpperCase(), asOf == null ? "" : asOf,
                    cs.getBigDecimal(4), trim(cs.getString(5)), trim(cs.getString(6)), trim(cs.getString(7)),
                    trim(cs.getString(8)), new SpResultCode(trim(cs.getString(9)), trim(cs.getString(10))));
        });
    }

    public SecurityInfo lookupOnce(String requestId, KeyType type, String value) {
        String sql = "CALL " + schema + ".refsp011(?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)";
        return jdbc.execute(sql, (CallableStatement cs) -> {
            cs.setString(1, requestId);
            cs.setString(2, type.code);
            cs.setString(3, value == null ? "" : value);
            for (int i = 4; i <= 15; i++) {
                int t = i == 11 ? Types.NUMERIC : Types.CHAR;
                cs.setNull(i, t);
                cs.registerOutParameter(i, t);
            }
            cs.execute();
            return new SecurityInfo(trim(cs.getString(4)), trim(cs.getString(5)), trim(cs.getString(6)),
                    trim(cs.getString(7)), trim(cs.getString(8)), trim(cs.getString(9)), trim(cs.getString(10)),
                    cs.getBigDecimal(11) == null ? 0 : cs.getBigDecimal(11).intValue(),
                    "Y".equals(trim(cs.getString(12))), "Y".equals(trim(cs.getString(13))),
                    new SpResultCode(trim(cs.getString(14)), trim(cs.getString(15))));
        });
    }

    public CusipCheck cusipOnce(String requestId, String cusip) {
        String sql = "CALL " + schema + ".refsp015(?,?,?,?,?,?,?,?)";
        String in = cusip == null ? "" : cusip.strip();
        return jdbc.execute(sql, (CallableStatement cs) -> {
            cs.setString(1, requestId);
            cs.setString(2, in);
            for (int i = 3; i <= 8; i++) {
                cs.setNull(i, Types.CHAR);
                cs.registerOutParameter(i, Types.CHAR);
            }
            cs.execute();
            return new CusipCheck(in, trim(cs.getString(3)), "Y".equals(trim(cs.getString(4))),
                    trim(cs.getString(5)), trim(cs.getString(6)),
                    new SpResultCode(trim(cs.getString(7)), trim(cs.getString(8))));
        });
    }

    private static String trim(String s) {
        return s == null ? "" : s.strip();
    }
}
