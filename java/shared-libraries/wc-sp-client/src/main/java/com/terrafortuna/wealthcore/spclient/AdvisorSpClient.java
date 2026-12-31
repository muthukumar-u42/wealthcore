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


    /**
     * ADVSP002 update registrations. The supplied registrations and states replace the stored values.
     * Status becomes ACTIVE when a registration S7, S65 or S66 remains, otherwise PENDING (ADV-BR-001).
     * 1001 bad input, 1404 unknown advisor, 1031 terminated. Idempotent on the request id (WC-SP-004).
     */
    public UpdateRegistrationsResult updateRegistrations(String requestId, String advisorId,
            UpdateRegistrationsRequest r) {
        return OrderSpClient.withRetry(() -> updateRegistrationsOnce(requestId, advisorId, r),
                UpdateRegistrationsResult::result);
    }

    public UpdateRegistrationsResult updateRegistrationsOnce(String requestId, String advisorId,
            UpdateRegistrationsRequest r) {
        String sql = "CALL " + schema + ".advsp002(?,?,?,?,?,?,?,?,?,?)";
        return jdbc.execute(sql, (CallableStatement cs) -> {
            cs.setString(1, requestId);
            cs.setString(2, nz(advisorId));
            cs.setString(3, nz(r.registrations()));
            cs.setString(4, nz(r.states()));
            cs.setString(5, nz(r.user()));
            for (int i = 6; i <= 10; i++) {
                cs.setNull(i, Types.CHAR);
                cs.registerOutParameter(i, Types.CHAR);
            }
            cs.execute();
            return new UpdateRegistrationsResult(trim(cs.getString(6)), trim(cs.getString(7)),
                    trim(cs.getString(8)), new SpResultCode(trim(cs.getString(9)), trim(cs.getString(10))));
        });
    }


    /**
     * ADVSP003 team and rep code maintenance. action R upserts a rep code, T a team, M a team member.
     * ADV-BR-004: a team rep code credits a team pool distributed by the member percentages.
     * A member percent must be > 0 and <= 100, and the team total including this member must not exceed 100 (1009).
     * 1001 bad input, 1404 unknown owner, team or advisor. Idempotent on the request id (WC-SP-004).
     */
    public TeamMaintResult maintainTeam(String requestId, TeamMaintRequest r) {
        return OrderSpClient.withRetry(() -> maintainTeamOnce(requestId, r), TeamMaintResult::result);
    }

    public TeamMaintResult maintainTeamOnce(String requestId, TeamMaintRequest r) {
        String sql = "CALL " + schema + ".advsp003(?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)";
        String[] in = {r.action(), r.repCode(), r.ownerType(), r.ownerId(), r.branch(),
                r.teamId(), r.teamName(), r.advisorId(), r.memberPct(), r.user()};
        return jdbc.execute(sql, (CallableStatement cs) -> {
            cs.setString(1, requestId);
            for (int i = 0; i < in.length; i++) {
                cs.setString(i + 2, nz(in[i]));
            }
            for (int i = 12; i <= 15; i++) {
                cs.setNull(i, Types.CHAR);
                cs.registerOutParameter(i, Types.CHAR);
            }
            cs.execute();
            return new TeamMaintResult(trim(cs.getString(12)), trim(cs.getString(13)),
                    new SpResultCode(trim(cs.getString(14)), trim(cs.getString(15))));
        });
    }


    /**
     * ADVSP004 split agreement submit. ADV-BR-002: 2 to 4 legs summing to 100.0000, exactly one primary,
     * approved by every leg advisor and the branch manager. ADV-BR-003: eff from on or before the business
     * date is retroactive and needs compliance and finance approval (1032).
     * 1001 bad input, 1007 agreement id exists, 1010 later split already in force, 1404 advisor not found.
     * Idempotent on the request id (WC-SP-004).
     */
    public SplitAgreementResult submitSplit(String requestId, SplitAgreementRequest r) {
        return OrderSpClient.withRetry(() -> submitSplitOnce(requestId, r), SplitAgreementResult::result);
    }

    public SplitAgreementResult submitSplitOnce(String requestId, SplitAgreementRequest r) {
        String sql = "CALL " + schema + ".advsp004(?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)";
        String[] in = {r.agreementId(), r.repCode(), r.effFrom(), r.effTo(), r.businessDate(),
                r.legs(), r.approved(), r.branchMgr(), r.compliance(), r.finance(), r.user()};
        return jdbc.execute(sql, (CallableStatement cs) -> {
            cs.setString(1, requestId);
            for (int i = 0; i < in.length; i++) {
                cs.setString(i + 2, nz(in[i]));
            }
            for (int i = 13; i <= 16; i++) {
                cs.setNull(i, Types.CHAR);
                cs.registerOutParameter(i, Types.CHAR);
            }
            cs.execute();
            return new SplitAgreementResult(trim(cs.getString(13)), trim(cs.getString(14)),
                    new SpResultCode(trim(cs.getString(15)), trim(cs.getString(16))));
        });
    }


    /**
     * ADVSP005 advisor active check. ADV-BR-001: ACTIVE only with a registration for the business
     * (S7 for commission C, S65/S66 for advisory A; blank accepts any of those) and, when a state is
     * supplied, a state licence for the client residence state.
     * 1001 bad input, 1006 not active or registration or state licence missing, 1404 unknown advisor.
     * Read only.
     */
    public AdvisorActiveResult checkActive(String advisorId, String business, String state) {
        return OrderSpClient.withRetry(() -> checkActiveOnce(advisorId, business, state),
                AdvisorActiveResult::result);
    }

    public AdvisorActiveResult checkActiveOnce(String advisorId, String business, String state) {
        String sql = "CALL " + schema + ".advsp005(?,?,?,?,?,?,?,?,?)";
        return jdbc.execute(sql, (CallableStatement cs) -> {
            cs.setString(1, nz(advisorId));
            cs.setString(2, nz(business));
            cs.setString(3, nz(state));
            for (int i = 4; i <= 9; i++) {
                cs.setNull(i, Types.CHAR);
                cs.registerOutParameter(i, Types.CHAR);
            }
            cs.execute();
            return new AdvisorActiveResult(trim(cs.getString(4)), trim(cs.getString(5)),
                    trim(cs.getString(6)), trim(cs.getString(7)),
                    new SpResultCode(trim(cs.getString(8)), trim(cs.getString(9))));
        });
    }


    /**
     * ADVSP006 payout statement inquiry. ADV-BR-061. Reads WCL_ADV.ADV_PAYOUT for one advisor and period YYYYMM.
     * 1001 bad input, 1404 no statement. Read only.
     */
    public PayoutStatementResult payoutStatement(String advisorId, String period) {
        return OrderSpClient.withRetry(() -> payoutStatementOnce(advisorId, period),
                PayoutStatementResult::result);
    }

    public PayoutStatementResult payoutStatementOnce(String advisorId, String period) {
        String sql = "CALL " + schema + ".advsp006(?,?,?,?,?,?,?,?,?,?)";
        return jdbc.execute(sql, (CallableStatement cs) -> {
            cs.setString(1, nz(advisorId));
            cs.setString(2, nz(period));
            for (int i = 3; i <= 10; i++) {
                cs.setNull(i, Types.CHAR);
                cs.registerOutParameter(i, Types.CHAR);
            }
            cs.execute();
            return new PayoutStatementResult(trim(cs.getString(3)), trim(cs.getString(4)),
                    trim(cs.getString(5)), trim(cs.getString(6)), trim(cs.getString(7)),
                    trim(cs.getString(8)),
                    new SpResultCode(trim(cs.getString(9)), trim(cs.getString(10))));
        });
    }

    private static String nz(String s) {
        return s == null ? "" : s;
    }

    private static String trim(String s) {
        return s == null ? "" : s.strip();
    }
}
