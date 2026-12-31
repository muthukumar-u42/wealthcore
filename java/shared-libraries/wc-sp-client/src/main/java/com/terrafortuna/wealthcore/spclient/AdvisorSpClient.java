/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spclient;

import com.terrafortuna.wealthcore.common.SpResultCode;
import java.sql.CallableStatement;
import java.sql.Types;
import org.springframework.jdbc.core.JdbcTemplate;

/**
 * Client for the ADV COBOL stored procedures (CALL wcl_adv.advspNNN -> wc-spbridge -> GnuCOBOL ADVSPNNN).
 * Technical failures (8xxx) are retried with the same request id (JV-SP-02).
 */
public class AdvisorSpClient {
    private final JdbcTemplate jdbc;
    private final String schema;

    public AdvisorSpClient(JdbcTemplate jdbc, String schema) {
        this.jdbc = jdbc;
        this.schema = schema;
    }

    /**
     * ADVSP001 create advisor. 1001 bad input, 1002 name or branch missing, 1007 advisor id already exists,
     * 1008 CRD number already used. A blank advisor id is assigned as the next ADV + 5 digits (ADV-BR-001).
     * Status is ACTIVE when a registration S7, S65 or S66 is present, otherwise PENDING.
     * Idempotent on the request id (WC-SP-004).
     */
    public CreateAdvisorResult createAdvisor(String requestId, CreateAdvisorRequest r) {
        return OrderSpClient.withRetry(() -> createAdvisorOnce(requestId, r), CreateAdvisorResult::result);
    }

    public CreateAdvisorResult createAdvisorOnce(String requestId, CreateAdvisorRequest r) {
        String sql = "CALL " + schema + ".advsp001(?,?,?,?,?,?,?,?,?,?,?,?,?)";
        String[] in = {r.advisorId(), r.name(), r.crdNo(), r.hireDate(), r.branch(),
                r.registrations(), r.states(), r.user()};
        return jdbc.execute(sql, (CallableStatement cs) -> {
            cs.setString(1, requestId);
            for (int i = 0; i < in.length; i++) {
                cs.setString(i + 2, nz(in[i]));
            }
            for (int i = 10; i <= 13; i++) {
                cs.setNull(i, Types.CHAR);
                cs.registerOutParameter(i, Types.CHAR);
            }
            cs.execute();
            return new CreateAdvisorResult(trim(cs.getString(10)), trim(cs.getString(11)),
                    new SpResultCode(trim(cs.getString(12)), trim(cs.getString(13))));
        });
    }

    private static String nz(String s) {
        return s == null ? "" : s;
    }

    private static String trim(String s) {
        return s == null ? "" : s.strip();
    }
}
