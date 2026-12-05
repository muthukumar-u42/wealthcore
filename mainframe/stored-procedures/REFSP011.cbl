      *================================================================*
      * REFSP011 - SECURITY LOOKUP STORED PROCEDURE                    *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * CALLER : ORDER ENTRY, ADVISOR WORKSTATION, MARKET DATA GATEWAY.*
      * IN  : KEY TYPE S SECURITY ID / C CUSIP / Y SYMBOL, KEY VALUE.  *
      *       A SYMBOL RESOLVES TO THE ACTIVE SECURITY FIRST (REF-BR-  *
      *       003: UNIQUE AMONG ACTIVE SECURITIES), ELSE THE MOST      *
      *       RECENTLY MAINTAINED ONE.                                 *
      * OUT : IDENTIFIERS, DESCRIPTION, CLASS, STATUS, RISK CLASS,     *
      *       MARGINABLE, AND TRADABLE Y ONLY WHEN STATUS IS ACTIVE    *
      *       (REF-BR-004 / ORD-BR-012).                               *
      * READ ONLY (IDEMPOTENT BY NATURE, WC-SP-004).                   *
      * RESULT : 0000 OK; 1001 BAD KEY TYPE; 1404 NOT FOUND; 8XXX TECH *
      * RULES  : REF-BR-003, REF-BR-004, WC-SP-002                     *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. REFSP011.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCSPWS.
       01  WS-H-KEY                     PIC X(20).
       01  WS-H-SECID                   PIC X(20).
       01  WS-H-CUSIP                   PIC X(20).
       01  WS-H-ISIN                    PIC X(20).
       01  WS-H-SYMBOL                  PIC X(20).
       01  WS-H-DESC                    PIC X(120).
       01  WS-H-CLASS                   PIC X(40).
       01  WS-H-STATUS                  PIC X(40).
       01  WS-H-RISK                    PIC S9(9) COMP.
       01  WS-H-MARGIN                  PIC X(1).
       LINKAGE SECTION.
       01  P-REQUEST-ID                 PIC X(36).
       01  P-KEY-TYPE                   PIC X(1).
       01  P-KEY-VALUE                  PIC X(12).
       01  P-SECURITY-ID                PIC X(12).
       01  P-CUSIP                      PIC X(9).
       01  P-ISIN                       PIC X(12).
       01  P-SYMBOL                     PIC X(10).
       01  P-DESCRIPTION                PIC X(60).
       01  P-ASSET-CLASS                PIC X(2).
       01  P-STATUS                     PIC X(8).
       01  P-RISK-CLASS                 PIC S9(1)
                                        SIGN LEADING SEPARATE.
       01  P-MARGINABLE                 PIC X(1).
       01  P-TRADABLE                   PIC X(1).
       01  P-RESULT-CODE                PIC X(4).
       01  P-RESULT-MSG                 PIC X(200).
       PROCEDURE DIVISION USING P-REQUEST-ID P-KEY-TYPE P-KEY-VALUE
               P-SECURITY-ID P-CUSIP P-ISIN P-SYMBOL P-DESCRIPTION
               P-ASSET-CLASS P-STATUS P-RISK-CLASS P-MARGINABLE
               P-TRADABLE P-RESULT-CODE P-RESULT-MSG.
       0000-MAIN.
           MOVE SPACES TO P-SECURITY-ID P-CUSIP P-ISIN P-SYMBOL
                          P-DESCRIPTION P-ASSET-CLASS P-STATUS
                          P-MARGINABLE P-RESULT-MSG
           MOVE 0   TO P-RISK-CLASS
           MOVE 'N' TO P-TRADABLE
           MOVE '0000' TO P-RESULT-CODE
           IF P-KEY-TYPE NOT = 'S' AND NOT = 'C' AND NOT = 'Y'
               MOVE '1001' TO P-RESULT-CODE
               STRING 'REF-BR-003 KEY TYPE MUST BE S, C OR Y'
                   DELIMITED BY SIZE INTO P-RESULT-MSG
               GOBACK
           END-IF
           PERFORM 1000-CONNECT
           IF P-RESULT-CODE NOT = '0000'
               GOBACK
           END-IF
           MOVE FUNCTION UPPER-CASE(P-KEY-VALUE) TO WS-H-KEY
           EVALUATE P-KEY-TYPE
               WHEN 'S'
                   EXEC SQL
                       SELECT SECURITY_ID, COALESCE(CUSIP, ' '),
                              COALESCE(ISIN, ' '),
                              COALESCE(SYMBOL, ' '),
                              COALESCE(DESCRIPTION, ' '),
                              COALESCE(ASSET_CLASS, ' '),
                              COALESCE(STATUS, ' '),
                              COALESCE(RISK_CLASS, 0),
                              COALESCE(MARGINABLE_FLAG, 'N')
                         INTO :WS-H-SECID, :WS-H-CUSIP, :WS-H-ISIN,
                              :WS-H-SYMBOL, :WS-H-DESC, :WS-H-CLASS,
                              :WS-H-STATUS, :WS-H-RISK, :WS-H-MARGIN
                         FROM WCL_REF.REF_SECURITY
                        WHERE SECURITY_ID = TRIM(:WS-H-KEY)
                   END-EXEC
               WHEN 'C'
                   EXEC SQL
                       SELECT SECURITY_ID, COALESCE(CUSIP, ' '),
                              COALESCE(ISIN, ' '),
                              COALESCE(SYMBOL, ' '),
                              COALESCE(DESCRIPTION, ' '),
                              COALESCE(ASSET_CLASS, ' '),
                              COALESCE(STATUS, ' '),
                              COALESCE(RISK_CLASS, 0),
                              COALESCE(MARGINABLE_FLAG, 'N')
                         INTO :WS-H-SECID, :WS-H-CUSIP, :WS-H-ISIN,
                              :WS-H-SYMBOL, :WS-H-DESC, :WS-H-CLASS,
                              :WS-H-STATUS, :WS-H-RISK, :WS-H-MARGIN
                         FROM WCL_REF.REF_SECURITY
                        WHERE CUSIP = TRIM(:WS-H-KEY)
                        ORDER BY UPD_TS DESC
                        LIMIT 1
                   END-EXEC
      *> RULE REF-BR-003 A SYMBOL NAMES ONE ACTIVE SECURITY
               WHEN 'Y'
                   EXEC SQL
                       SELECT SECURITY_ID, COALESCE(CUSIP, ' '),
                              COALESCE(ISIN, ' '),
                              COALESCE(SYMBOL, ' '),
                              COALESCE(DESCRIPTION, ' '),
                              COALESCE(ASSET_CLASS, ' '),
                              COALESCE(STATUS, ' '),
                              COALESCE(RISK_CLASS, 0),
                              COALESCE(MARGINABLE_FLAG, 'N')
                         INTO :WS-H-SECID, :WS-H-CUSIP, :WS-H-ISIN,
                              :WS-H-SYMBOL, :WS-H-DESC, :WS-H-CLASS,
                              :WS-H-STATUS, :WS-H-RISK, :WS-H-MARGIN
                         FROM WCL_REF.REF_SECURITY
                        WHERE SYMBOL = TRIM(:WS-H-KEY)
                        ORDER BY CASE WHEN STATUS = 'ACTIVE' THEN 0
                                      ELSE 1 END, UPD_TS DESC
                        LIMIT 1
                   END-EXEC
           END-EVALUATE
           EVALUATE TRUE
               WHEN SQLCODE = 100
                   MOVE '1404' TO P-RESULT-CODE
                   STRING 'SECURITY ' WS-H-KEY ' NOT FOUND'
                       DELIMITED BY SIZE INTO P-RESULT-MSG
               WHEN SQLCODE NOT = 0
                   PERFORM 9000-SQL-ERROR
               WHEN OTHER
                   MOVE WS-H-SECID  TO P-SECURITY-ID
                   MOVE WS-H-CUSIP  TO P-CUSIP
                   MOVE WS-H-ISIN   TO P-ISIN
                   MOVE WS-H-SYMBOL TO P-SYMBOL
                   MOVE WS-H-DESC   TO P-DESCRIPTION
                   MOVE WS-H-CLASS  TO P-ASSET-CLASS
                   MOVE WS-H-STATUS TO P-STATUS
                   MOVE WS-H-RISK   TO P-RISK-CLASS
                   MOVE WS-H-MARGIN TO P-MARGINABLE
      *> RULE REF-BR-004 ONLY AN ACTIVE SECURITY IS TRADABLE
                   IF WS-H-STATUS = 'ACTIVE'
                       MOVE 'Y' TO P-TRADABLE
                   END-IF
                   STRING 'SECURITY ' DELIMITED BY SIZE
                          WS-H-SECID DELIMITED BY SPACE
                          ' ' DELIMITED BY SIZE
                          WS-H-STATUS DELIMITED BY SPACE
                          INTO P-RESULT-MSG
           END-EVALUATE
           EXEC SQL ROLLBACK END-EXEC
           GOBACK.
       COPY WCSPPROC.
      *> GIXPP APPENDS ITS CURSOR-DECLARATION BLOCK AFTER THE LAST LINE.
       9999-END-OF-PROGRAM.
           GOBACK.
