/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spclient;

import com.terrafortuna.wealthcore.common.SpResultCode;
import java.sql.CallableStatement;
import java.sql.Types;
import java.util.Arrays;
import java.util.List;
import org.springframework.jdbc.core.JdbcTemplate;

/**
 * Wrapper for the CLI stored procedures: CLISP002 open account (Client Onboarding, GS-10/GS-12) and CLISP006
 * account inquiry (order entry, servicing). Same retry contract as {@link OrderSpClient} (JV-SP-02: 8xxx retried
 * with the same request id, at most 3 times; CLISP002 is idempotent on the request id, WC-SP-004).
 */
public class ClientSpClient {
    private final JdbcTemplate jdbc;
    private final String schema;

    public ClientSpClient(JdbcTemplate jdbc, String schema) {
        this.jdbc = jdbc;
        this.schema = schema;
    }

    /** CLISP002. Throws BusinessRule on 1xxx (e.g. 1005 CLI-BR-005), Technical after retries. */
    public OpenAccountResult openAccount(String requestId, OpenAccountRequest req) {
        return OrderSpClient.withRetry(() -> openOnce(requestId, req), OpenAccountResult::result);
    }

    /**
     * CLISP006. {@code checkDigit} may be null for internal callers; a client-keyed caller passes the digit and a
     * mismatch is rejected (1001 CLI-BR-001). Throws BusinessRule on 1001/1404.
     */
    public AccountInfo account(String requestId, String accountNo, String checkDigit) {
        return OrderSpClient.withRetry(() -> accountOnce(requestId, accountNo, checkDigit), AccountInfo::result);
    }

    public OpenAccountResult openOnce(String requestId, OpenAccountRequest r) {
        String sql = "CALL " + schema + ".clisp002(?,?,?,?,?,?,?,?,?,?,?,?,?)";
        return jdbc.execute(sql, (CallableStatement cs) -> {
            cs.setString(1, requestId);
            cs.setString(2, nz(r.clientId()));
            cs.setString(3, nz(r.acctType()));
            cs.setString(4, nz(r.advisorId()));
            cs.setString(5, nz(r.feeScheduleId()));
            cs.setString(6, nz(r.lotMethod()));
            cs.setString(7, nz(r.marginAgreementDate()));
            String json = nz(r.profileJson());
            cs.setString(8, json.length() > 500 ? json.substring(0, 500) : json);
            for (int i = 9; i <= 13; i++) {
                cs.setNull(i, Types.CHAR);
                cs.registerOutParameter(i, Types.CHAR);
            }
            cs.execute();
            return new OpenAccountResult(trim(cs.getString(9)), trim(cs.getString(10)), trim(cs.getString(11)),
                    new SpResultCode(trim(cs.getString(12)), trim(cs.getString(13))));
        });
    }

    public AccountInfo accountOnce(String requestId, String accountNo, String checkDigit) {
        String sql = "CALL " + schema + ".clisp006(?,?,?,?,?,?,?,?,?,?,?,?,?,?)";
        String acct = nz(accountNo).toUpperCase();
        return jdbc.execute(sql, (CallableStatement cs) -> {
            cs.setString(1, requestId);
            cs.setString(2, acct);
            cs.setString(3, checkDigit == null || checkDigit.isBlank() ? " " : checkDigit.strip());
            for (int i = 4; i <= 14; i++) {
                cs.setNull(i, Types.CHAR);
                cs.registerOutParameter(i, Types.CHAR);
            }
            cs.execute();
            String rst = trim(cs.getString(10));
            List<String> codes = rst.isEmpty() ? List.of() : Arrays.asList(rst.split("\\s+"));
            return new AccountInfo(acct, trim(cs.getString(4)), trim(cs.getString(5)), trim(cs.getString(6)),
                    trim(cs.getString(7)), trim(cs.getString(8)), trim(cs.getString(9)), codes,
                    "Y".equals(trim(cs.getString(11))), "Y".equals(trim(cs.getString(12))),
                    new SpResultCode(trim(cs.getString(13)), trim(cs.getString(14))));
        });
    }

    /**
     * CLISP009 restriction maintenance (CL04): {@code action} A add (reason required, {@code effTo} yyyyMMdd or null
     * for open-ended) or R remove. 1001 bad input / unknown code, 1030 system-owned code (RST-CIP / RST-KYC /
     * RST-90D / RST-PDT), 1031 closed account, 1404 account or active code not found, 1409 already active or the
     * 5 restriction slots are in use.
     */
    public RestrictionResult restriction(String requestId, String accountNo, String action, String code,
            String reason, String effTo, String user) {
        return OrderSpClient.withRetry(() -> restrictionOnce(requestId, accountNo, action, code, reason, effTo, user),
                RestrictionResult::result);
    }

    public RestrictionResult restrictionOnce(String requestId, String accountNo, String action, String code,
            String reason, String effTo, String user) {
        String sql = "CALL " + schema + ".clisp009(?,?,?,?,?,?,?,?,?,?,?)";
        String acct = nz(accountNo).toUpperCase();
        return jdbc.execute(sql, (CallableStatement cs) -> {
            cs.setString(1, requestId);
            cs.setString(2, acct);
            cs.setString(3, nz(action));
            cs.setString(4, nz(code).toUpperCase());
            cs.setString(5, nz(reason));
            cs.setString(6, nz(effTo));
            cs.setString(7, nz(user));
            for (int i = 8; i <= 11; i++) {
                cs.setNull(i, Types.CHAR);
                cs.registerOutParameter(i, Types.CHAR);
            }
            cs.execute();
            return new RestrictionResult(acct, trim(cs.getString(8)), trim(cs.getString(9)),
                    new SpResultCode(trim(cs.getString(10)), trim(cs.getString(11))));
        });
    }

    /**
     * CLISP007 account closure (CL08, CLI-BR-031). {@code finalStep} false moves OPEN / RESTRICTED to CLOSING, true
     * moves CLOSING to CLOSED. Both refuse with 1409 while positions, cash (unless {@code finalCheckIssued}),
     * working orders, open fails or unpaid entitlements remain; the message lists them, e.g.
     * {@code CASH(60000.00) ORDERS(50)}. 1031 already closed, 1404 unknown account.
     */
    public ClosureResult closure(String requestId, String accountNo, boolean finalStep, boolean finalCheckIssued,
            String user) {
        return OrderSpClient.withRetry(() -> closureOnce(requestId, accountNo, finalStep, finalCheckIssued, user),
                ClosureResult::result);
    }

    public ClosureResult closureOnce(String requestId, String accountNo, boolean finalStep, boolean finalCheckIssued,
            String user) {
        String sql = "CALL " + schema + ".clisp007(?,?,?,?,?,?,?,?,?)";
        String acct = nz(accountNo).toUpperCase();
        return jdbc.execute(sql, (CallableStatement cs) -> {
            cs.setString(1, requestId);
            cs.setString(2, acct);
            cs.setString(3, finalStep ? "F" : "C");
            cs.setString(4, finalCheckIssued ? "Y" : "N");
            cs.setString(5, nz(user));
            for (int i = 6; i <= 9; i++) {
                cs.setNull(i, Types.CHAR);
                cs.registerOutParameter(i, Types.CHAR);
            }
            cs.execute();
            return new ClosureResult(acct, trim(cs.getString(6)),
                    new SpResultCode(trim(cs.getString(8)), trim(cs.getString(9))));
        });
    }

    /**
     * CLISP003 update profile (CL06, CLI-BR-024): saves the client investment profile and applies it to the
     * client's accounts that are not closed with profile date = today; a save without changes is a refresh. Blank
     * fields keep their values. 1001 bad input, 1005 CLI-BR-005 (margin account would drop below tolerance 3 /
     * liquid net worth 25000), 1031 client closed, 1404 client not found. Idempotent on the request id (WC-SP-004).
     */
    public ProfileResult updateProfile(String requestId, String clientId, ProfileUpdateRequest r) {
        return OrderSpClient.withRetry(() -> updateProfileOnce(requestId, clientId, r), ProfileResult::result);
    }

    public ProfileResult updateProfileOnce(String requestId, String clientId, ProfileUpdateRequest r) {
        String sql = "CALL " + schema + ".clisp003(?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)";
        String client = nz(clientId).toUpperCase();
        return jdbc.execute(sql, (CallableStatement cs) -> {
            cs.setString(1, requestId);
            cs.setString(2, client);
            cs.setString(3, nz(r.objective()));
            cs.setString(4, nz(r.riskTolerance()));
            cs.setString(5, nz(r.timeHorizon()));
            cs.setString(6, nz(r.liquidityNeed()));
            cs.setString(7, nz(r.liquidNetWorth()));
            cs.setString(8, nz(r.riskRating()));
            cs.setString(9, nz(r.pepFlag()));
            cs.setString(10, nz(r.w9Status()));
            cs.setString(11, nz(r.user()));
            for (int i = 12; i <= 21; i++) {
                cs.setNull(i, Types.CHAR);
                cs.registerOutParameter(i, Types.CHAR);
            }
            cs.execute();
            return new ProfileResult(client, trim(cs.getString(12)), trim(cs.getString(13)),
                    trim(cs.getString(14)), trim(cs.getString(15)), trim(cs.getString(16)),
                    trim(cs.getString(17)), trim(cs.getString(18)), trim(cs.getString(19)),
                    new SpResultCode(trim(cs.getString(20)), trim(cs.getString(21))));
        });
    }

    /**
     * CLISP004 add SSI (CL05, STL-BR-012): stores an account-specific (scope A) or client-default (scope C) standing
     * settlement instruction. An active SSI for the same scope, owner and asset class is replaced and kept as
     * history. 1001 bad input, 1030 maker = checker or call-back not Y, 1031 closed, 1032 RST-OFAC / RST-FRZE
     * active, 1404 account / client not found. Idempotent on the request id (WC-SP-004).
     */
    public SsiResult addSsi(String requestId, SsiRequest r) {
        return OrderSpClient.withRetry(() -> addSsiOnce(requestId, r), SsiResult::result);
    }

    public SsiResult addSsiOnce(String requestId, SsiRequest r) {
        String sql = "CALL " + schema + ".clisp004(?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)";
        return jdbc.execute(sql, (CallableStatement cs) -> {
            cs.setString(1, requestId);
            cs.setString(2, nz(r.scope()).toUpperCase());
            cs.setString(3, nz(r.accountNo()).toUpperCase());
            cs.setString(4, nz(r.clientId()).toUpperCase());
            cs.setString(5, nz(r.assetClass()));
            cs.setString(6, nz(r.method()));
            cs.setString(7, nz(r.dtcParticipant()));
            cs.setString(8, nz(r.agentId()));
            cs.setString(9, nz(r.agentAccount()));
            cs.setString(10, nz(r.beneficiary()));
            cs.setString(11, nz(r.maker()));
            cs.setString(12, nz(r.checker()));
            cs.setString(13, nz(r.callback()));
            for (int i = 14; i <= 19; i++) {
                cs.setNull(i, Types.CHAR);
                cs.registerOutParameter(i, Types.CHAR);
            }
            cs.execute();
            return new SsiResult(trim(cs.getString(14)), trim(cs.getString(15)), trim(cs.getString(16)),
                    trim(cs.getString(17)), new SpResultCode(trim(cs.getString(18)), trim(cs.getString(19))));
        });
    }

    /**
     * CLISP005 record KYC result. {@code resultType}: CV CIP documentary verified (CLI-BR-020), AD AML watch-list
     * decision T / F (CLI-BR-021), ED EDD approved (CLI-BR-022), KR periodic review completed (CLI-BR-023, lifts
     * RST-KYC). 1001 bad input, 1020 CIP not awaiting documents, 1021 decision not T / F, 1031 client closed,
     * 1404 client not found. Idempotent on the request id (WC-SP-004).
     */
    public KycResult recordKyc(String requestId, String clientId, String resultType, String decision, String approver,
            String note) {
        return OrderSpClient.withRetry(() -> recordKycOnce(requestId, clientId, resultType, decision, approver, note),
                KycResult::result);
    }

    public KycResult recordKycOnce(String requestId, String clientId, String resultType, String decision,
            String approver, String note) {
        String sql = "CALL " + schema + ".clisp005(?,?,?,?,?,?,?,?,?,?,?,?,?)";
        String client = nz(clientId).toUpperCase();
        return jdbc.execute(sql, (CallableStatement cs) -> {
            cs.setString(1, requestId);
            cs.setString(2, client);
            cs.setString(3, nz(resultType));
            cs.setString(4, nz(decision));
            cs.setString(5, nz(approver));
            cs.setString(6, nz(note));
            for (int i = 7; i <= 13; i++) {
                cs.setNull(i, Types.CHAR);
                cs.registerOutParameter(i, Types.CHAR);
            }
            cs.execute();
            return new KycResult(client, trim(cs.getString(7)), trim(cs.getString(8)), trim(cs.getString(9)),
                    trim(cs.getString(10)), trim(cs.getString(11)),
                    new SpResultCode(trim(cs.getString(12)), trim(cs.getString(13))));
        });
    }

    /**
     * CLISP008 beneficiary maintenance (CL07): A add, C change share, R remove. The active shares of a tier never
     * exceed 100.00 and a tier holds at most 10 (1409), duplicate name in a tier 1409, 1001 bad input, 1031 closed
     * account, 1404 account / beneficiary not found. Idempotent on the request id (WC-SP-004).
     */
    public BeneficiaryResult beneficiary(String requestId, String accountNo, BeneficiaryRequest r) {
        return OrderSpClient.withRetry(() -> beneficiaryOnce(requestId, accountNo, r), BeneficiaryResult::result);
    }

    public BeneficiaryResult beneficiaryOnce(String requestId, String accountNo, BeneficiaryRequest r) {
        String sql = "CALL " + schema + ".clisp008(?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)";
        String acct = nz(accountNo).toUpperCase();
        return jdbc.execute(sql, (CallableStatement cs) -> {
            cs.setString(1, requestId);
            cs.setString(2, acct);
            cs.setString(3, nz(r.action()).toUpperCase());
            cs.setString(4, nz(r.beneficiaryId()));
            cs.setString(5, nz(r.tier()));
            cs.setString(6, nz(r.name()));
            cs.setString(7, nz(r.relation()));
            cs.setString(8, nz(r.dob()));
            cs.setString(9, nz(r.share()));
            cs.setString(10, nz(r.user()));
            for (int i = 11; i <= 16; i++) {
                cs.setNull(i, Types.CHAR);
                cs.registerOutParameter(i, Types.CHAR);
            }
            cs.execute();
            return new BeneficiaryResult(acct, trim(cs.getString(11)), trim(cs.getString(12)),
                    trim(cs.getString(13)), trim(cs.getString(14)),
                    new SpResultCode(trim(cs.getString(15)), trim(cs.getString(16))));
        });
    }

    /**
     * CLISP001 create client: 1002 CLI-BR-002 mandatory data, 1003 CLI-BR-003 under 18, 1007 CLI-BR-007 duplicate
     * (the existing client id is returned), 1001 bad input. The client starts ACTIVE with CIP PEND (CLI-BR-020).
     * Idempotent on the request id (WC-SP-004).
     */
    public CreateClientResult createClient(String requestId, CreateClientRequest r) {
        return OrderSpClient.withRetry(() -> createClientOnce(requestId, r), CreateClientResult::result);
    }

    public CreateClientResult createClientOnce(String requestId, CreateClientRequest r) {
        String sql = "CALL " + schema + ".clisp001(?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)";
        String[] in = {r.clientType(), r.lastName(), r.firstName(), r.dob(), r.taxIdHash(), r.tinType(),
                r.citizenship(), r.residence(), r.addrLine1(), r.employment(), r.trustedContact(), r.pepFlag(),
                r.riskTolerance(), r.objective(), r.liquidNetWorth(), r.w9Status(), r.w8SignDate(), r.forceNew(),
                r.approvedBy(), r.user()};
        return jdbc.execute(sql, (CallableStatement cs) -> {
            cs.setString(1, requestId);
            for (int i = 0; i < in.length; i++) {
                cs.setString(i + 2, nz(in[i]));
            }
            for (int i = 22; i <= 26; i++) {
                cs.setNull(i, Types.CHAR);
                cs.registerOutParameter(i, Types.CHAR);
            }
            cs.execute();
            return new CreateClientResult(trim(cs.getString(22)), trim(cs.getString(23)), trim(cs.getString(24)),
                    new SpResultCode(trim(cs.getString(25)), trim(cs.getString(26))));
        });
    }

    private static String nz(String s) {
        return s == null ? "" : s;
    }

    private static String trim(String s) {
        return s == null ? "" : s.strip();
    }
}
