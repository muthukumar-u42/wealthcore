      *================================================================*
      * CLIB1100 - CLIENT / ACCOUNT MAINTENANCE BATCH                  *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JCLIMAIN STEP CM020. APPLIES THE BRANCH-OPERATIONS /        *
      * ONBOARDING MAINTENANCE FILE (CLICMNT, WCFILHDR FRAMED) - THE   *
      * BATCH COUNTERPART OF CL02/CL04 AND CLISP001/002/009:            *
      *  NC NEW CLIENT  (CLI-BR-002 MANDATORY DATA, 003 AGE, 007 DUP)  *
      *  OA OPEN ACCOUNT (CLI-BR-005 MARGIN, 006 ADVISORY, ADVISOR     *
      *     ACTIVE); CLIENT-ID '*PREV' = CLIENT CREATED JUST BEFORE    *
      *  UP PROFILE UPDATE  CL CLOSE (CLI-BR-031)                      *
      *  RA/RR RESTRICTION ADD/REMOVE (CLI-BR-030, MAKER-CHECKER)      *
      *  CV CIP DOCUMENTARY VERIFIED   AD AML WATCH DECISION T/F       *
      *  ED EDD APPROVED   KR PERIODIC KYC REVIEW COMPLETED            *
      * ACCOUNT-KEYED REQUESTS MUST CARRY THE VERIFICATION DIGIT       *
      * (CLIU1020, CLI-BR-001). IDS COME FROM WCSU0040 (CLI CLIENTID / *
      * CLI ACCTNO). NEW ACCOUNTS START PENDING WITH RST-CIP UNTIL     *
      * CLIB2100 VERIFIES THE CLIENT (CLI-BR-020).                     *
      * RESTART: RE-RUNNABLE; A RERUN REJECTS ITS NEW CLIENTS AS       *
      * DUPLICATES (1007) AND THEIR '*PREV' ACCOUNTS AS UNRESOLVED.    *
      * RULES : CLI-BR-001..007, CLI-BR-020, CLI-BR-021, CLI-BR-022,   *
      *         CLI-BR-023, CLI-BR-025, CLI-BR-030, CLI-BR-031          *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CLIB1100.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT MNT-FILE     ASSIGN TO CLIMNT
               ORGANIZATION IS SEQUENTIAL.
           SELECT CLT-FILE     ASSIGN TO CLICLNT
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS CLTF-KEY FILE STATUS IS WS-FS-CLT.
           SELECT ACT-FILE     ASSIGN TO CLIACCT
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS ACTF-KEY FILE STATUS IS WS-FS-ACT.
           SELECT ADV-FILE     ASSIGN TO ADVMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS ADVF-KEY FILE STATUS IS WS-FS-ADV.
           SELECT FEE-FILE     ASSIGN TO FEESCHD
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS FEEF-KEY FILE STATUS IS WS-FS-FEE.
           SELECT POS-FILE     ASSIGN TO POSMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS POSF-KEY FILE STATUS IS WS-FS-POS.
           SELECT CSH-FILE     ASSIGN TO CSHBAL
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS CSHF-KEY FILE STATUS IS WS-FS-CSH.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  MNT-FILE RECORDING MODE F.
       01  MNT-REC                      PIC X(400).
       FD  CLT-FILE.
       01  CLTF-REC.
           05  CLTF-KEY                 PIC X(10).
           05  FILLER                   PIC X(590).
       FD  ACT-FILE.
       01  ACTF-REC.
           05  ACTF-KEY                 PIC X(10).
           05  FILLER                   PIC X(590).
       FD  ADV-FILE.
       01  ADVF-REC.
           05  ADVF-KEY                 PIC X(8).
           05  FILLER                   PIC X(392).
       FD  FEE-FILE.
       01  FEEF-REC.
           05  FEEF-KEY                 PIC X(8).
           05  FILLER                   PIC X(192).
       FD  POS-FILE.
       01  POSF-REC.
           05  POSF-KEY                 PIC X(22).
           05  FILLER                   PIC X(178).
       FD  CSH-FILE.
       01  CSHF-REC.
           05  CSHF-KEY                 PIC X(10).
           05  FILLER                   PIC X(190).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY WCTRDREC.
       COPY CLIWCOMN.
       COPY CLICCLNT.
       COPY CLICACCT.
       COPY CLICMNT.
       COPY CLICVDLK.
       COPY WCSEQLNK.
       COPY ADVCADVM.
       COPY POSCPOSM.
       COPY CSHCBALM.
       01  WS-FS-ADV                    PIC X(2).
       01  WS-FS-FEE                    PIC X(2).
       01  WS-FS-POS                    PIC X(2).
       01  WS-FS-CSH                    PIC X(2).
       01  WS-OK                        PIC X(1).
           88  REQ-OK                       VALUE 'Y'.
       01  WS-CODE                      PIC X(4).
       01  WS-RULE                      PIC X(12).
       01  WS-FIELD                     PIC X(30).
       01  WS-VALUE                     PIC X(40).
       01  WS-MSG                       PIC X(120).
       01  WS-PREV-CLIENT               PIC X(10) VALUE SPACES.
       01  WS-AGE                       PIC S9(4) COMP.
       01  WS-I                         PIC S9(4) COMP.
       01  WS-SCHED                     PIC X(8).
       01  WS-OPEN-QTY                  PIC S9(13)V9(4) COMP-3.
       01  WS-ID-NUM                    PIC 9(8).
       01  WS-ADDR-UP                   PIC X(40).
       01  WS-PO-CNT                    PIC S9(4) COMP.
       01  WS-DUP-TAB.
           05  WS-DUP-N                 PIC S9(4) COMP VALUE 0.
           05  WS-DUP-E OCCURS 3000 TIMES.
               10  DT-TIN               PIC X(16).
               10  DT-DOB               PIC 9(8).
               10  DT-CLIENT            PIC X(10).
       01  WS-CNT-NC                    PIC 9(5) VALUE 0.
       01  WS-CNT-OA                    PIC 9(5) VALUE 0.
       01  WS-CNT-OTHER                 PIC 9(5) VALUE 0.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'CLIB1100' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT MNT-FILE ADV-FILE FEE-FILE POS-FILE CSH-FILE
           OPEN I-O CLT-FILE ACT-FILE
           OPEN OUTPUT REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-CLT NOT = '00' OR WS-FS-ACT NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON CLICLNT/CLIACCT' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM 1000-LOAD-CLIENTS
           PERFORM 8000-LOAD-ACCOUNTS
           PERFORM 1100-READ-HEADER
           PERFORM UNTIL WS-EOF = 'Y'
               PERFORM 1200-READ-NEXT
               IF WS-EOF NOT = 'Y'
                   PERFORM 2000-ONE-REQUEST
               END-IF
           END-PERFORM
           MOVE WS-CNT-NC TO WS-DISP-CNT
           DISPLAY 'CLIB1100 NEW CLIENTS        ' WS-DISP-CNT
           MOVE WS-CNT-OA TO WS-DISP-CNT
           DISPLAY 'CLIB1100 ACCOUNTS OPENED    ' WS-DISP-CNT
           MOVE WS-CNT-OTHER TO WS-DISP-CNT
           DISPLAY 'CLIB1100 OTHER MAINTENANCE  ' WS-DISP-CNT
           CLOSE MNT-FILE CLT-FILE ACT-FILE ADV-FILE FEE-FILE
                 POS-FILE CSH-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *    TIN HASH + DOB TABLE FOR THE DUPLICATE CHECK (CLI-BR-007)
       1000-LOAD-CLIENTS.
           MOVE LOW-VALUES TO CLTF-KEY
           START CLT-FILE KEY IS NOT LESS THAN CLTF-KEY
               INVALID KEY MOVE '10' TO WS-FS-CLT
           END-START
           PERFORM UNTIL WS-FS-CLT = '10'
               READ CLT-FILE NEXT INTO CLI-CLIENT-REC
                   AT END MOVE '10' TO WS-FS-CLT
               END-READ
               IF WS-FS-CLT NOT = '10' AND WS-DUP-N < 3000
                   ADD 1 TO WS-DUP-N
                   MOVE CC-TAX-ID-HASH TO DT-TIN(WS-DUP-N)
                   MOVE CC-DOB         TO DT-DOB(WS-DUP-N)
                   MOVE CC-CLIENT-ID   TO DT-CLIENT(WS-DUP-N)
               END-IF
           END-PERFORM
           MOVE '00' TO WS-FS-CLT.
      *> RULE WC-TRC-002 MAINTENANCE FILE HEADER/TRAILER
       1100-READ-HEADER.
           READ MNT-FILE
               AT END MOVE 'Y' TO WS-EOF
           END-READ
           MOVE MNT-REC(1:160) TO WC-FILHDR-REC
           MOVE 'CHKH'      TO FH-CTL-FUNCTION
           MOVE 'CLIMAINT'  TO FH-CTL-FILE-ID
           MOVE RX-BUS-DATE TO FH-CTL-BUS-DATE
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           IF FH-CTL-RESULT NOT = '00'
               MOVE 'U0102' TO RX-ABEND-CODE
               MOVE FH-CTL-MESSAGE TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF.
       1200-READ-NEXT.
           READ MNT-FILE
               AT END
                   MOVE 'U0103' TO RX-ABEND-CODE
                   MOVE 'CLIMNT ENDED WITHOUT A TRAILER'
                     TO RX-ABEND-REASON
                   PERFORM 9900-ABEND
           END-READ
           IF MNT-REC(1:2) = 'TL'
               MOVE MNT-REC(1:160) TO WC-FILHDR-REC
               MOVE 'CHKT' TO FH-CTL-FUNCTION
               CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
               IF FH-CTL-RESULT NOT = '00'
                   MOVE 'U0104' TO RX-ABEND-CODE
                   MOVE FH-CTL-MESSAGE TO RX-ABEND-REASON
                   PERFORM 9900-ABEND
               END-IF
               MOVE 'Y' TO WS-EOF
           ELSE
               MOVE MNT-REC TO CLI-MAINT-REC
               ADD 1 TO WS-READ-CNT
               MOVE 'ACC '        TO FH-CTL-FUNCTION
               MOVE MT-LIQUID-NET-WORTH TO FH-CTL-AMOUNT
               MOVE MT-REQUEST-ID TO FH-CTL-KEY
               CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           END-IF.
      *----------------------------------------------------------------*
       2000-ONE-REQUEST.
           MOVE 'Y' TO WS-OK
           MOVE SPACES TO WS-CODE WS-RULE WS-FIELD WS-VALUE WS-MSG
           IF MT-CLIENT-ID = '*PREV'
               MOVE WS-PREV-CLIENT TO MT-CLIENT-ID
           END-IF
           IF MT-ACCOUNT-NO NOT = SPACES
               PERFORM 2100-CHECK-DIGIT
           END-IF
           IF REQ-OK
               EVALUATE MT-ACTION
                   WHEN 'NC'  PERFORM 3000-NEW-CLIENT
                   WHEN 'OA'  PERFORM 4000-OPEN-ACCOUNT
                   WHEN 'UP'  PERFORM 5000-UPDATE-PROFILE
                   WHEN 'CL'  PERFORM 5500-CLOSE-ACCOUNT
                   WHEN 'RA'  PERFORM 6000-RESTRICTION
                   WHEN 'RR'  PERFORM 6000-RESTRICTION
                   WHEN 'CV'  PERFORM 7000-CIP-DOCUMENTARY
                   WHEN 'AD'  PERFORM 7100-AML-DECISION
                   WHEN 'ED'  PERFORM 7200-EDD-APPROVED
                   WHEN 'KR'  PERFORM 7300-KYC-REVIEWED
                   WHEN OTHER
                       MOVE '1000' TO WS-CODE
                       MOVE 'CLI-BR-002' TO WS-RULE
                       MOVE 'MT-ACTION' TO WS-FIELD
                       MOVE MT-ACTION TO WS-VALUE
                       MOVE 'UNKNOWN MAINTENANCE ACTION' TO WS-MSG
                       MOVE 'N' TO WS-OK
               END-EVALUATE
           END-IF
           IF NOT REQ-OK
               PERFORM 2900-REJECT
           END-IF.
      *> RULE CLI-BR-001 VERIFICATION DIGIT REQUIRED ON ACCOUNT-KEYED
      *> REQUESTS (OA ASSIGNS THE NUMBER, SO IT CARRIES NONE)
       2100-CHECK-DIGIT.
           IF MT-ACTION = 'OA'
               EXIT PARAGRAPH
           END-IF
           MOVE MT-ACCOUNT-NO TO VD-ID
           CALL 'CLIU1020' USING CLI-VD-PARMS CLI-JW-PARMS
           IF VD-RESULT NOT = '00' OR MT-ACCT-CHECK NOT NUMERIC
              OR MT-ACCT-CHECK NOT = VD-CHECK-DIGIT
               MOVE '1001' TO WS-CODE
               MOVE 'CLI-BR-001' TO WS-RULE
               MOVE 'MT-ACCT-CHECK' TO WS-FIELD
               STRING MT-ACCOUNT-NO '-' MT-ACCT-CHECK
                   DELIMITED BY SIZE INTO WS-VALUE
               MOVE 'VERIFICATION DIGIT MISMATCH' TO WS-MSG
               MOVE 'N' TO WS-OK
               EXIT PARAGRAPH
           END-IF
           MOVE MT-ACCOUNT-NO TO ACTF-KEY
           READ ACT-FILE INTO CLI-ACCOUNT-REC
               INVALID KEY
                   MOVE '1404' TO WS-CODE
                   MOVE 'CLI-BR-001' TO WS-RULE
                   MOVE 'MT-ACCOUNT-NO' TO WS-FIELD
                   MOVE MT-ACCOUNT-NO TO WS-VALUE
                   MOVE 'ACCOUNT NOT FOUND' TO WS-MSG
                   MOVE 'N' TO WS-OK
                   MOVE '00' TO WS-FS-ACT
           END-READ
           IF REQ-OK AND MT-CLIENT-ID = SPACES
               MOVE AC-CLIENT-ID TO MT-CLIENT-ID
           END-IF.
       2200-READ-CLIENT.
           MOVE MT-CLIENT-ID TO CLTF-KEY
           READ CLT-FILE INTO CLI-CLIENT-REC
               INVALID KEY
                   MOVE '1404' TO WS-CODE
                   MOVE 'CLI-BR-001' TO WS-RULE
                   MOVE 'MT-CLIENT-ID' TO WS-FIELD
                   MOVE MT-CLIENT-ID TO WS-VALUE
                   MOVE 'CLIENT NOT FOUND' TO WS-MSG
                   MOVE 'N' TO WS-OK
                   MOVE '00' TO WS-FS-CLT
           END-READ.
       2800-REWRITE-CLIENT.
           MOVE RX-BUS-DATE TO CC-LAST-MAINT-DATE
           MOVE CLI-CLIENT-REC TO CLTF-REC
           REWRITE CLTF-REC
           ADD 1 TO WS-WRITE-CNT WS-CTL-COUNT.
       2900-REJECT.
           MOVE WS-RULE  TO ER-RULE-ID
           MOVE 4        TO ER-SEVERITY
           STRING MT-REQUEST-ID ' ' MT-ACTION
               DELIMITED BY SIZE INTO ER-RECORD-KEY
           MOVE WS-FIELD TO ER-FIELD-NAME
           MOVE WS-VALUE TO ER-FIELD-VALUE
           STRING WS-CODE ' ' WS-RULE ' ' WS-MSG
               DELIMITED BY '  ' INTO ER-MESSAGE
           DISPLAY 'CLIB1100 RESULT ' MT-REQUEST-ID ' ' WS-CODE ' '
                   WS-RULE ' ' WS-MSG(1:60)
           PERFORM 9200-WRITE-REJECT.
      *----------------------------------------------------------------*
       3000-NEW-CLIENT.
           PERFORM 3100-MANDATORY
           IF REQ-OK
               PERFORM 3200-AGE
           END-IF
           IF REQ-OK
               PERFORM 3300-DUPLICATE
           END-IF
           IF NOT REQ-OK
               MOVE SPACES TO WS-PREV-CLIENT
               EXIT PARAGRAPH
           END-IF
           MOVE 'CLI'       TO SQP-APP
           MOVE 'CLIENTID'  TO SQP-NAME
           MOVE RX-BUS-DATE TO SQP-BUS-DATE
           CALL 'WCSU0040' USING WC-SEQ-PARMS
           MOVE SQP-VALUE(2:8) TO WS-ID-NUM
           INITIALIZE CLI-CLIENT-REC
           STRING 'CL' WS-ID-NUM DELIMITED BY SIZE INTO CC-CLIENT-ID
           MOVE MT-CLIENT-TYPE      TO CC-CLIENT-TYPE
           MOVE 'ACTIVE'            TO CC-STATUS
           MOVE MT-LAST-NAME        TO CC-LAST-NAME
           MOVE MT-FIRST-NAME       TO CC-FIRST-NAME
           MOVE MT-DOB              TO CC-DOB
           MOVE MT-TAX-ID-HASH      TO CC-TAX-ID-HASH
           MOVE MT-TIN-TYPE         TO CC-TIN-TYPE
           MOVE MT-CITIZENSHIP      TO CC-CITIZENSHIP
           MOVE MT-RESIDENCE        TO CC-RESIDENCE
           MOVE MT-ADDR-LINE1       TO CC-ADDR-LINE1
           MOVE MT-ADDR-CITY        TO CC-ADDR-CITY
           MOVE MT-ADDR-STATE       TO CC-ADDR-STATE
           MOVE MT-ADDR-ZIP         TO CC-ADDR-ZIP
           MOVE MT-EMPLOYMENT       TO CC-EMPLOYMENT
           MOVE MT-OCCUPATION-CLASS TO CC-OCCUPATION-CLASS
           MOVE MT-TRUSTED-CONTACT  TO CC-TRUSTED-CONTACT
           MOVE MT-PEP-FLAG         TO CC-PEP-FLAG
           MOVE MT-HIGH-RISK-JURIS  TO CC-HIGH-RISK-JURIS
           MOVE MT-BEARER-SHARES    TO CC-BEARER-SHARES
           MOVE MT-WIRES-OVER-1M    TO CC-WIRES-OVER-1M
           MOVE MT-CIP-FLAGS(1:1)   TO CC-CIP-NAME-MATCH
           MOVE MT-CIP-FLAGS(2:1)   TO CC-CIP-DOB-MATCH
           MOVE MT-CIP-FLAGS(3:1)   TO CC-CIP-ADDR-MATCH
           MOVE MT-CIP-FLAGS(4:1)   TO CC-CIP-TIN-VALID
           MOVE 'PEND'              TO CC-CIP-STATUS
           MOVE RX-BUS-DATE         TO CC-CIP-START-DATE
           MOVE 'N '                TO CC-WATCH-STATUS
           MOVE 'LOW '              TO CC-RISK-RATING
           MOVE MT-LIQUID-NET-WORTH TO CC-LIQUID-NET-WORTH
           MOVE MT-RISK-TOLERANCE   TO CC-RISK-TOLERANCE
           MOVE RX-BUS-DATE         TO CC-PROFILE-DATE CC-CREATED-DATE
           PERFORM 3400-TAX-DOCS
      *    FIRST REVIEW CYCLE STARTS AT ONBOARDING; CLIB2300 SETS THE
      *    NEXT REVIEW DATE FROM THE RATING (CLI-BR-023)
           MOVE RX-BUS-DATE         TO CC-LAST-REVIEW-DATE
           MOVE RX-BUS-DATE         TO CC-LAST-MAINT-DATE
           MOVE CLI-CLIENT-REC TO CLTF-REC
           WRITE CLTF-REC
               INVALID KEY
                   MOVE 'U0105' TO RX-ABEND-CODE
                   MOVE 'CLIENT ID ALREADY ON CLICLNT - CHECK SEQCTL'
                     TO RX-ABEND-REASON
                   PERFORM 9900-ABEND
           END-WRITE
           ADD 1 TO WS-WRITE-CNT WS-CTL-COUNT WS-CNT-NC
           IF WS-DUP-N < 3000
               ADD 1 TO WS-DUP-N
               MOVE CC-TAX-ID-HASH TO DT-TIN(WS-DUP-N)
               MOVE CC-DOB         TO DT-DOB(WS-DUP-N)
               MOVE CC-CLIENT-ID   TO DT-CLIENT(WS-DUP-N)
           END-IF
           MOVE CC-CLIENT-ID TO WS-PREV-CLIENT
           DISPLAY 'CLIB1100 RESULT ' MT-REQUEST-ID ' 0000 CLIENT '
                   CC-CLIENT-ID ' CREATED'
           DISPLAY 'WC.EVT.CLI.CLIENT.CREATED ' CC-CLIENT-ID ' '
                   CC-CLIENT-TYPE ' ' MT-REQUEST-ID.
      *> RULE CLI-BR-002 MANDATORY DATA FOR INDIVIDUALS (NO PO BOX,
      *> TIN OR FOREIGN ID, CITIZENSHIP, EMPLOYMENT, PROFILE, TRUSTED
      *> CONTACT GIVEN OR DECLINED); ENTITIES NEED NAME + TIN
       3100-MANDATORY.
           MOVE 'CLI-BR-002' TO WS-RULE
           MOVE '1002' TO WS-CODE
           MOVE FUNCTION UPPER-CASE(MT-ADDR-LINE1) TO WS-ADDR-UP
           MOVE 0 TO WS-PO-CNT
           INSPECT WS-ADDR-UP TALLYING WS-PO-CNT FOR ALL 'PO BOX'
                                                     ALL 'P.O. BOX'
                                                     ALL 'P O BOX'
           EVALUATE TRUE
               WHEN MT-CLIENT-TYPE NOT = 'IND' AND NOT = 'JNT'
                    AND NOT = 'ENT' AND NOT = 'TRST'
                   MOVE 'MT-CLIENT-TYPE' TO WS-FIELD
                   MOVE 'CLIENT TYPE MUST BE IND, JNT, ENT OR TRST'
                     TO WS-MSG
               WHEN MT-LAST-NAME = SPACES
                   MOVE 'MT-LAST-NAME' TO WS-FIELD
                   MOVE 'LEGAL NAME REQUIRED' TO WS-MSG
               WHEN MT-TAX-ID-HASH = SPACES
                   MOVE 'MT-TAX-ID-HASH' TO WS-FIELD
                   MOVE 'TIN OR FOREIGN ID REQUIRED' TO WS-MSG
               WHEN MT-CLIENT-TYPE = 'ENT' OR MT-CLIENT-TYPE = 'TRST'
                   MOVE SPACES TO WS-MSG
               WHEN MT-FIRST-NAME = SPACES
                   MOVE 'MT-FIRST-NAME' TO WS-FIELD
                   MOVE 'LEGAL NAME REQUIRED' TO WS-MSG
               WHEN MT-DOB NOT NUMERIC OR MT-DOB = 0
                   MOVE 'MT-DOB' TO WS-FIELD
                   MOVE 'DATE OF BIRTH REQUIRED' TO WS-MSG
               WHEN MT-ADDR-LINE1 = SPACES OR WS-PO-CNT > 0
                   MOVE 'MT-ADDR-LINE1' TO WS-FIELD
                   MOVE MT-ADDR-LINE1 TO WS-VALUE
                   MOVE 'RESIDENTIAL ADDRESS REQUIRED - NO PO BOX'
                     TO WS-MSG
               WHEN MT-CITIZENSHIP = SPACES
                   MOVE 'MT-CITIZENSHIP' TO WS-FIELD
                   MOVE 'CITIZENSHIP REQUIRED' TO WS-MSG
               WHEN MT-EMPLOYMENT = SPACES
                   MOVE 'MT-EMPLOYMENT' TO WS-FIELD
                   MOVE 'EMPLOYMENT STATUS REQUIRED' TO WS-MSG
               WHEN MT-RISK-TOLERANCE NOT NUMERIC
                    OR MT-RISK-TOLERANCE < 1 OR MT-RISK-TOLERANCE > 5
                    OR MT-OBJECTIVE = SPACES
                   MOVE 'MT-RISK-TOLERANCE' TO WS-FIELD
                   MOVE 'INVESTMENT PROFILE REQUIRED (RISK 1-5)'
                     TO WS-MSG
               WHEN MT-TRUSTED-CONTACT NOT = 'Y' AND NOT = 'D'
                   MOVE 'MT-TRUSTED-CONTACT' TO WS-FIELD
                   MOVE 'TRUSTED CONTACT MUST BE GIVEN OR DECLINED'
                     TO WS-MSG
               WHEN OTHER
                   MOVE SPACES TO WS-MSG
           END-EVALUATE
           IF WS-MSG NOT = SPACES
               MOVE 'N' TO WS-OK
           END-IF.
      *> RULE CLI-BR-003 INDIVIDUALS MUST BE 18 OR OLDER
       3200-AGE.
           IF MT-CLIENT-TYPE = 'IND' OR MT-CLIENT-TYPE = 'JNT'
               COMPUTE WS-AGE = (RX-BUS-DATE - MT-DOB) / 10000
               IF WS-AGE < 18
                   MOVE '1003' TO WS-CODE
                   MOVE 'CLI-BR-003' TO WS-RULE
                   MOVE 'MT-DOB' TO WS-FIELD
                   MOVE MT-DOB TO WS-VALUE
                   MOVE 'CLIENT UNDER 18' TO WS-MSG
                   MOVE 'N' TO WS-OK
               END-IF
           END-IF.
      *> RULE CLI-BR-007 DUPLICATE TIN HASH + DOB -> 1007 UNLESS
      *> FORCE-NEW WITH COMPLIANCE APPROVAL
       3300-DUPLICATE.
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-DUP-N
               IF DT-TIN(WS-I) = MT-TAX-ID-HASH AND
                  DT-DOB(WS-I) = MT-DOB
                   IF MT-FORCE-NEW = 'Y' AND MT-APPROVED-BY NOT = SPACES
                       DISPLAY 'CLIB1100 FORCE-NEW APPROVED BY '
                               MT-APPROVED-BY ' DUPLICATE OF '
                               DT-CLIENT(WS-I)
                   ELSE
                       MOVE '1007' TO WS-CODE
                       MOVE 'CLI-BR-007' TO WS-RULE
                       MOVE 'MT-TAX-ID-HASH' TO WS-FIELD
                       MOVE DT-CLIENT(WS-I) TO WS-VALUE
                       STRING 'DUPLICATE CLIENT - EXISTING '
                              DT-CLIENT(WS-I)
                           DELIMITED BY SIZE INTO WS-MSG
                       MOVE 'N' TO WS-OK
                   END-IF
                   EXIT PERFORM
               END-IF
           END-PERFORM.
      *> RULE CLI-BR-025 W-9 FOR US PERSONS, W-8BEN VALID TO THE END OF
      *> THE 3RD CALENDAR YEAR AFTER SIGNING (CLI-EX-4)
       3400-TAX-DOCS.
           IF MT-W9-STATUS NOT = SPACES
               MOVE MT-W9-STATUS TO CC-W9-STATUS
           END-IF
           IF MT-W8-SIGN-DATE NUMERIC AND MT-W8-SIGN-DATE > 0
               MOVE MT-W8-SIGN-DATE TO CC-W8-SIGN-DATE
               COMPUTE CC-W8-EXPIRY =
                   (FUNCTION INTEGER-PART(MT-W8-SIGN-DATE
                       / 10000) + 3) * 10000 + 1231
           END-IF
           EVALUATE TRUE
               WHEN CC-CITIZENSHIP = 'US' OR CC-RESIDENCE = 'US'
                   IF CC-W9-CERTIFIED
                       MOVE 'NONE' TO CC-WITHHOLD-FLAG
                   ELSE
                       MOVE 'BKUP' TO CC-WITHHOLD-FLAG
                   END-IF
               WHEN CC-W8-EXPIRY >= RX-BUS-DATE
                   MOVE 'NONE' TO CC-WITHHOLD-FLAG
               WHEN OTHER
                   MOVE 'NRA ' TO CC-WITHHOLD-FLAG
           END-EVALUATE.
      *----------------------------------------------------------------*
       4000-OPEN-ACCOUNT.
           IF MT-CLIENT-ID = SPACES
               MOVE '1404' TO WS-CODE
               MOVE 'CLI-BR-001' TO WS-RULE
               MOVE 'MT-CLIENT-ID' TO WS-FIELD
               MOVE 'CLIENT NOT RESOLVED (*PREV NOT CREATED)' TO WS-MSG
               MOVE 'N' TO WS-OK
               EXIT PARAGRAPH
           END-IF
           PERFORM 2200-READ-CLIENT
           IF NOT REQ-OK
               EXIT PARAGRAPH
           END-IF
           PERFORM 4100-CLIENT-STANDING
           IF REQ-OK
               EVALUATE MT-ACCT-TYPE
                   WHEN 'MG' PERFORM 4200-MARGIN
                   WHEN 'AD' PERFORM 4300-ADVISORY
                   WHEN 'CA' CONTINUE
                   WHEN 'IR'
                       IF MT-MARGIN-AGREEMENT NUMERIC AND
                          MT-MARGIN-AGREEMENT > 0
                           PERFORM 4200-MARGIN
                       END-IF
                   WHEN OTHER
                       MOVE '1000' TO WS-CODE
                       MOVE 'CLI-BR-002' TO WS-RULE
                       MOVE 'MT-ACCT-TYPE' TO WS-FIELD
                       MOVE MT-ACCT-TYPE TO WS-VALUE
                       MOVE 'ACCOUNT TYPE MUST BE CA, MG, IR OR AD'
                         TO WS-MSG
                       MOVE 'N' TO WS-OK
               END-EVALUATE
           END-IF
           IF REQ-OK
               PERFORM 4400-ADVISOR-ACTIVE
           END-IF
           IF REQ-OK
               PERFORM 4500-WRITE-ACCOUNT
           END-IF.
      *    CIP VERIFIED OR PENDING <= 30 DAYS, NOT BLOCKED, NOT CLOSED
       4100-CLIENT-STANDING.
           MOVE CC-CIP-START-DATE TO WS-DT-IN
           MOVE 30 TO WS-DT-DAYS
           PERFORM 8150-ADD-DAYS
           EVALUATE TRUE
               WHEN CC-STATUS = 'CLOSED'
                   MOVE '1031' TO WS-CODE
                   MOVE 'CLI-BR-031' TO WS-RULE
                   MOVE 'CLIENT CLOSED' TO WS-MSG
               WHEN CC-CIP-REJECTED
                   MOVE '1020' TO WS-CODE
                   MOVE 'CLI-BR-020' TO WS-RULE
                   MOVE 'CIP REJECTED' TO WS-MSG
               WHEN NOT CC-CIP-VERIFIED AND RX-BUS-DATE > WS-DT-OUT
                   MOVE '1020' TO WS-CODE
                   MOVE 'CLI-BR-020' TO WS-RULE
                   MOVE 'CIP NOT VERIFIED WITHIN 30 DAYS' TO WS-MSG
               WHEN CC-WATCH-BLOCKED
                   MOVE '1021' TO WS-CODE
                   MOVE 'CLI-BR-021' TO WS-RULE
                   MOVE 'CLIENT BLOCKED - WATCH LIST TRUE MATCH'
                     TO WS-MSG
               WHEN OTHER
                   CONTINUE
           END-EVALUATE
           IF WS-MSG NOT = SPACES
               MOVE 'CC-CIP-STATUS' TO WS-FIELD
               MOVE CC-CLIENT-ID TO WS-VALUE
               MOVE 'N' TO WS-OK
           END-IF.
      *> RULE CLI-BR-005 MARGIN: SIGNED AGREEMENT, NON-IRA, LIQUID NET
      *> WORTH >= 25,000, RISK TOLERANCE >= 3 (GS-12)
       4200-MARGIN.
           MOVE '1005' TO WS-CODE
           MOVE 'CLI-BR-005' TO WS-RULE
           EVALUATE TRUE
               WHEN MT-MARGIN-AGREEMENT NOT NUMERIC
                    OR MT-MARGIN-AGREEMENT = 0
                   MOVE 'MT-MARGIN-AGREEMENT' TO WS-FIELD
                   MOVE 'MARGIN AGREEMENT NOT SIGNED' TO WS-MSG
               WHEN MT-REGISTRATION-IRA
                   MOVE 'MT-ACCT-TYPE' TO WS-FIELD
                   MOVE 'IRA CANNOT CARRY MARGIN (REG T)' TO WS-MSG
               WHEN CC-LIQUID-NET-WORTH < 25000
                   MOVE 'CC-LIQUID-NET-WORTH' TO WS-FIELD
                   MOVE CC-LIQUID-NET-WORTH TO WS-DISP-AMT
                   MOVE WS-DISP-AMT TO WS-VALUE
                   MOVE 'LIQUID NET WORTH BELOW 25000' TO WS-MSG
               WHEN CC-RISK-TOLERANCE < 3
                   MOVE 'CC-RISK-TOLERANCE' TO WS-FIELD
                   MOVE CC-RISK-TOLERANCE TO WS-VALUE
                   MOVE 'RISK TOLERANCE BELOW 3' TO WS-MSG
               WHEN OTHER
                   MOVE SPACES TO WS-CODE WS-RULE
           END-EVALUATE
           IF WS-MSG NOT = SPACES
               MOVE 'N' TO WS-OK
           END-IF.
      *> RULE CLI-BR-006 ADVISORY: FEE SCHEDULE KNOWN TO FEE, PRIMARY
      *> ADVISOR ACTIVE WITH SERIES 65 OR 66
       4300-ADVISORY.
           MOVE MT-FEE-SCHED TO FEEF-KEY
           READ FEE-FILE
               INVALID KEY
                   MOVE '1006' TO WS-CODE
                   MOVE 'CLI-BR-006' TO WS-RULE
                   MOVE 'MT-FEE-SCHED' TO WS-FIELD
                   MOVE MT-FEE-SCHED TO WS-VALUE
                   MOVE 'FEE SCHEDULE NOT FOUND' TO WS-MSG
                   MOVE 'N' TO WS-OK
                   EXIT PARAGRAPH
           END-READ
           MOVE MT-ADVISOR-ID TO ADVF-KEY
           READ ADV-FILE INTO ADV-ADVISOR-REC
               INVALID KEY MOVE SPACES TO AM-REG-S65 AM-REG-S66
           END-READ
           IF AM-REG-S65 NOT = 'Y' AND AM-REG-S66 NOT = 'Y'
               MOVE '1006' TO WS-CODE
               MOVE 'CLI-BR-006' TO WS-RULE
               MOVE 'MT-ADVISOR-ID' TO WS-FIELD
               MOVE MT-ADVISOR-ID TO WS-VALUE
               MOVE 'ADVISOR LACKS SERIES 65/66' TO WS-MSG
               MOVE 'N' TO WS-OK
           END-IF.
       4400-ADVISOR-ACTIVE.
           MOVE MT-ADVISOR-ID TO ADVF-KEY
           READ ADV-FILE INTO ADV-ADVISOR-REC
               INVALID KEY MOVE SPACES TO AM-STATUS
           END-READ
           IF NOT AM-ACTIVE
               MOVE '1006' TO WS-CODE
               MOVE 'CLI-BR-006' TO WS-RULE
               MOVE 'MT-ADVISOR-ID' TO WS-FIELD
               MOVE MT-ADVISOR-ID TO WS-VALUE
               MOVE 'PRIMARY ADVISOR NOT ACTIVE IN ADV' TO WS-MSG
               MOVE 'N' TO WS-OK
           END-IF.
       4500-WRITE-ACCOUNT.
           MOVE 'CLI'       TO SQP-APP
           MOVE 'ACCTNO'    TO SQP-NAME
           MOVE RX-BUS-DATE TO SQP-BUS-DATE
           CALL 'WCSU0040' USING WC-SEQ-PARMS
           MOVE SQP-VALUE(2:8) TO WS-ID-NUM
           INITIALIZE CLI-ACCOUNT-REC
           STRING 'AC' WS-ID-NUM DELIMITED BY SIZE INTO AC-ACCOUNT-NO
           MOVE AC-ACCOUNT-NO TO VD-ID
           CALL 'CLIU1020' USING CLI-VD-PARMS CLI-JW-PARMS
           MOVE VD-CHECK-DIGIT  TO AC-ACCT-CHECK
           MOVE CC-CLIENT-ID    TO AC-CLIENT-ID
           STRING 'HH' CC-CLIENT-ID(3:8) DELIMITED BY SIZE
               INTO AC-HOUSEHOLD-ID
           MOVE MT-ACCT-TYPE    TO AC-ACCT-TYPE
           MOVE RX-BUS-DATE     TO AC-OPEN-DATE AC-STATUS-DATE
           MOVE MT-OBJECTIVE    TO AC-OBJECTIVE
           MOVE 10              TO AC-TIME-HORIZON
           MOVE 'LOW '          TO AC-LIQUIDITY-NEED
           MOVE MT-LOT-METHOD   TO AC-LOT-METHOD
           IF AC-LOT-METHOD = SPACES
               MOVE 'FIFO' TO AC-LOT-METHOD
           END-IF
           MOVE MT-SWEEP-FLAG   TO AC-SWEEP-FLAG
           MOVE MT-ADVISOR-ID   TO AC-PRIMARY-ADV
           MOVE AM-BRANCH       TO AC-BRANCH
           STRING 'R' MT-ADVISOR-ID(4:5) '01' DELIMITED BY SIZE
               INTO AC-REP-CODE
           MOVE 'N' TO AC-EMPLOYEE-FLAG AC-CONC-EXEMPT AC-STMT-IN-LIEU
                       AC-MARGIN-AGREEMENT
           MOVE 'Y' TO AC-EDELIVERY
           MOVE CC-ADDR-STATE   TO AC-RES-STATE
           MOVE 'SSI-DEFAULT'   TO AC-SSI-ID
           IF MT-ACCT-TYPE = 'MG'
               MOVE 'Y' TO AC-MARGIN-AGREEMENT
           END-IF
           IF MT-ACCT-TYPE = 'AD'
               MOVE MT-FEE-SCHED TO AC-ADV-FEE-SCHED
           END-IF
           MOVE 'EQ-STD-01'     TO AC-COMM-SCHED-EQ
           MOVE 'FI-STD-01'     TO AC-COMM-SCHED-FI
           COMPUTE AC-CLIENT-AGE = (RX-BUS-DATE - CC-DOB) / 10000
           PERFORM 8520-SYNC-FIELDS
           IF CC-CIP-VERIFIED
               MOVE 'OPEN'    TO AC-STATUS
           ELSE
               MOVE 'PENDING' TO AC-STATUS
               MOVE 'RST-CIP' TO AC-RST-CODE(1)
               MOVE CC-CIP-START-DATE TO WS-DT-IN
               MOVE 30 TO WS-DT-DAYS
               PERFORM 8150-ADD-DAYS
               MOVE WS-DT-OUT TO AC-RST-EXPIRY(1)
           END-IF
           MOVE CLI-ACCOUNT-REC TO ACTF-REC
           WRITE ACTF-REC
               INVALID KEY
                   MOVE 'U0105' TO RX-ABEND-CODE
                   MOVE 'ACCOUNT NO ALREADY ON CLIACCT - CHECK SEQCTL'
                     TO RX-ABEND-REASON
                   PERFORM 9900-ABEND
           END-WRITE
           IF WS-ACT-N < 3000
               PERFORM 8050-ADD-ACCT-TAB
           END-IF
           ADD 1 TO WS-WRITE-CNT WS-CTL-COUNT WS-CNT-OA
           DISPLAY 'CLIB1100 RESULT ' MT-REQUEST-ID ' 0000 ACCOUNT '
                   AC-ACCOUNT-NO '-' AC-ACCT-CHECK ' ' AC-ACCT-TYPE
                   ' ' AC-STATUS ' CLIENT ' AC-CLIENT-ID
           DISPLAY 'WC.EVT.CLI.ACCOUNT.OPENED ' AC-ACCOUNT-NO ' '
                   AC-CLIENT-ID ' ' AC-ACCT-TYPE ' ' AC-STATUS.
      *----------------------------------------------------------------*
      *    UP: ONLY FIELDS PRESENT ON THE REQUEST CHANGE; ANY CHANGE
      *    REFRESHES THE INVESTMENT PROFILE DATE (CLI-BR-024)
       5000-UPDATE-PROFILE.
           PERFORM 2200-READ-CLIENT
           IF NOT REQ-OK
               EXIT PARAGRAPH
           END-IF
           IF MT-ADDR-LINE1 NOT = SPACES
               MOVE FUNCTION UPPER-CASE(MT-ADDR-LINE1) TO WS-ADDR-UP
               MOVE 0 TO WS-PO-CNT
               INSPECT WS-ADDR-UP TALLYING WS-PO-CNT FOR ALL 'PO BOX'
                                                     ALL 'P.O. BOX'
               IF WS-PO-CNT > 0
                   MOVE '1002' TO WS-CODE
                   MOVE 'CLI-BR-002' TO WS-RULE
                   MOVE 'MT-ADDR-LINE1' TO WS-FIELD
                   MOVE MT-ADDR-LINE1 TO WS-VALUE
                   MOVE 'RESIDENTIAL ADDRESS REQUIRED - NO PO BOX'
                     TO WS-MSG
                   MOVE 'N' TO WS-OK
                   EXIT PARAGRAPH
               END-IF
               MOVE MT-ADDR-LINE1 TO CC-ADDR-LINE1
               MOVE MT-ADDR-CITY  TO CC-ADDR-CITY
               MOVE MT-ADDR-STATE TO CC-ADDR-STATE
               MOVE MT-ADDR-ZIP   TO CC-ADDR-ZIP
           END-IF
           IF MT-EMPLOYMENT NOT = SPACES
               MOVE MT-EMPLOYMENT TO CC-EMPLOYMENT
           END-IF
           IF MT-OCCUPATION-CLASS NOT = SPACES
               MOVE MT-OCCUPATION-CLASS TO CC-OCCUPATION-CLASS
           END-IF
           IF MT-PEP-FLAG NOT = SPACES
               MOVE MT-PEP-FLAG TO CC-PEP-FLAG
           END-IF
           IF MT-WIRES-OVER-1M NOT = SPACES
               MOVE MT-WIRES-OVER-1M TO CC-WIRES-OVER-1M
           END-IF
           IF MT-LIQUID-NET-WORTH NOT = 0
               MOVE MT-LIQUID-NET-WORTH TO CC-LIQUID-NET-WORTH
           END-IF
           IF MT-RISK-TOLERANCE NUMERIC AND MT-RISK-TOLERANCE > 0
               MOVE MT-RISK-TOLERANCE TO CC-RISK-TOLERANCE
           END-IF
           PERFORM 3400-TAX-DOCS
           MOVE RX-BUS-DATE TO CC-PROFILE-DATE
           PERFORM 2800-REWRITE-CLIENT
           MOVE 'SYNC' TO WS-ACT-OP
           PERFORM 8500-CLIENT-ACCOUNTS
           IF MT-OBJECTIVE NOT = SPACES AND MT-ACCOUNT-NO NOT = SPACES
               MOVE MT-ACCOUNT-NO TO ACTF-KEY
               READ ACT-FILE INTO CLI-ACCOUNT-REC
               MOVE MT-OBJECTIVE TO AC-OBJECTIVE
               MOVE CLI-ACCOUNT-REC TO ACTF-REC
               REWRITE ACTF-REC
           END-IF
           ADD 1 TO WS-CNT-OTHER
           DISPLAY 'CLIB1100 RESULT ' MT-REQUEST-ID ' 0000 PROFILE '
                   CC-CLIENT-ID ' UPDATED ' MT-ACCOUNT-NO '-'
                   MT-ACCT-CHECK.
      *> RULE CLI-BR-031 CLOSING NEEDS ZERO POSITIONS AND ZERO CASH
       5500-CLOSE-ACCOUNT.
           IF MT-ACCOUNT-NO = SPACES
               MOVE '1404' TO WS-CODE
               MOVE 'CLI-BR-031' TO WS-RULE
               MOVE 'ACCOUNT NUMBER REQUIRED' TO WS-MSG
               MOVE 'N' TO WS-OK
               EXIT PARAGRAPH
           END-IF
           MOVE 0 TO WS-OPEN-QTY
           MOVE MT-ACCOUNT-NO TO POSF-KEY
           START POS-FILE KEY IS NOT LESS THAN POSF-KEY
               INVALID KEY MOVE '10' TO WS-FS-POS
           END-START
           PERFORM UNTIL WS-FS-POS = '10'
               READ POS-FILE NEXT INTO POS-POSITION-REC
                   AT END MOVE '10' TO WS-FS-POS
               END-READ
               IF WS-FS-POS NOT = '10'
                   IF PM-ACCOUNT-NO NOT = MT-ACCOUNT-NO
                       MOVE '10' TO WS-FS-POS
                   ELSE
                       ADD PM-TD-QTY PM-SD-QTY PM-SHORT-QTY
                           PM-PENDING-BUY PM-PENDING-SELL
                           TO WS-OPEN-QTY
                   END-IF
               END-IF
           END-PERFORM
           MOVE MT-ACCOUNT-NO TO CSHF-KEY
           READ CSH-FILE INTO CSH-BALANCE-REC
               INVALID KEY INITIALIZE CSH-BALANCE-REC
           END-READ
           EVALUATE TRUE
               WHEN WS-OPEN-QTY NOT = 0
                   MOVE 'POSITIONS STILL OPEN' TO WS-MSG
               WHEN CB-CASH-BAL NOT = 0 OR CB-SWEEP-BAL NOT = 0
                    OR CB-MARGIN-DEBIT NOT = 0
                   MOVE 'CASH OR SWEEP BALANCE NOT ZERO' TO WS-MSG
               WHEN OTHER
                   CONTINUE
           END-EVALUATE
           IF WS-MSG NOT = SPACES
               MOVE '1031' TO WS-CODE
               MOVE 'CLI-BR-031' TO WS-RULE
               MOVE 'MT-ACCOUNT-NO' TO WS-FIELD
               MOVE MT-ACCOUNT-NO TO WS-VALUE
               MOVE 'N' TO WS-OK
               EXIT PARAGRAPH
           END-IF
           MOVE MT-ACCOUNT-NO TO ACTF-KEY
           READ ACT-FILE INTO CLI-ACCOUNT-REC
           MOVE 'CLOSING' TO AC-STATUS
           MOVE RX-BUS-DATE TO AC-STATUS-DATE
           MOVE CLI-ACCOUNT-REC TO ACTF-REC
           REWRITE ACTF-REC
           ADD 1 TO WS-CNT-OTHER WS-WRITE-CNT
           DISPLAY 'CLIB1100 RESULT ' MT-REQUEST-ID ' 0000 ACCOUNT '
                   MT-ACCOUNT-NO ' CLOSING'.
      *> RULE CLI-BR-030 RESTRICTION CODES; RST-90D / RST-PDT ARE SET
      *> ONLY BY RSK; EVERY CHANGE NEEDS A CHECKER (MT-APPROVED-BY)
       6000-RESTRICTION.
           MOVE 'CLI-BR-030' TO WS-RULE
           MOVE '1030' TO WS-CODE
           MOVE 'MT-RST-CODE' TO WS-FIELD
           MOVE MT-RST-CODE TO WS-VALUE
           EVALUATE TRUE
               WHEN MT-ACCOUNT-NO = SPACES
                   MOVE 'ACCOUNT NUMBER REQUIRED' TO WS-MSG
               WHEN MT-APPROVED-BY = SPACES
                   MOVE 'RESTRICTION CHANGE NEEDS A CHECKER' TO WS-MSG
               WHEN MT-RST-CODE = 'RST-90D' OR MT-RST-CODE = 'RST-PDT'
                   MOVE 'RST-90D/RST-PDT ARE OWNED BY RSK' TO WS-MSG
               WHEN MT-RST-CODE NOT = 'RST-CIP' AND NOT = 'RST-OFAC'
                    AND NOT = 'RST-KYC' AND NOT = 'RST-LEGL'
                    AND NOT = 'RST-DECD' AND NOT = 'RST-ESCH'
                   MOVE 'UNKNOWN RESTRICTION CODE' TO WS-MSG
               WHEN OTHER
                   CONTINUE
           END-EVALUATE
           IF WS-MSG NOT = SPACES
               MOVE 'N' TO WS-OK
               EXIT PARAGRAPH
           END-IF
           MOVE MT-ACCOUNT-NO TO ACTF-KEY
           READ ACT-FILE INTO CLI-ACCOUNT-REC
           MOVE 'N' TO WS-ACT-CHANGED
           MOVE MT-RST-CODE TO WS-RST-CODE
           MOVE MT-RST-EXPIRY TO WS-RST-EXPIRY
           IF MT-RST-EXPIRY NOT NUMERIC OR MT-RST-EXPIRY = 0
               MOVE 99991231 TO WS-RST-EXPIRY
           END-IF
           IF MT-ACTION = 'RA'
               PERFORM 8530-ADD-RESTRICTION
           ELSE
               PERFORM 8540-DEL-RESTRICTION
           END-IF
           IF WS-ACT-CHANGED = 'Y'
               MOVE CLI-ACCOUNT-REC TO ACTF-REC
               REWRITE ACTF-REC
               ADD 1 TO WS-WRITE-CNT
           END-IF
           ADD 1 TO WS-CNT-OTHER
           DISPLAY 'CLIB1100 RESULT ' MT-REQUEST-ID ' 0000 ' MT-ACTION
                   ' ' MT-RST-CODE ' ' MT-ACCOUNT-NO ' BY '
                   MT-APPROVED-BY.
      *> RULE CLI-BR-020 DOCUMENTARY VERIFICATION COMPLETES CIP
       7000-CIP-DOCUMENTARY.
           PERFORM 2200-READ-CLIENT
           IF NOT REQ-OK
               EXIT PARAGRAPH
           END-IF
           IF NOT CC-CIP-DOCUMENTARY AND NOT CC-CIP-PENDING
               MOVE '1020' TO WS-CODE
               MOVE 'CLI-BR-020' TO WS-RULE
               MOVE 'CC-CIP-STATUS' TO WS-FIELD
               MOVE CC-CIP-STATUS TO WS-VALUE
               MOVE 'CIP NOT AWAITING DOCUMENTS' TO WS-MSG
               MOVE 'N' TO WS-OK
               EXIT PARAGRAPH
           END-IF
           MOVE 'VER ' TO CC-CIP-STATUS
           MOVE RX-BUS-DATE TO CC-CIP-DATE
           PERFORM 2800-REWRITE-CLIENT
           MOVE 'RSTD' TO WS-ACT-OP
           MOVE 'RST-CIP' TO WS-RST-CODE
           PERFORM 8500-CLIENT-ACCOUNTS
           MOVE 'STAT' TO WS-ACT-OP
           MOVE 'OPEN' TO WS-NEW-STATUS
           PERFORM 8500-CLIENT-ACCOUNTS
           ADD 1 TO WS-CNT-OTHER
           DISPLAY 'CLIB1100 RESULT ' MT-REQUEST-ID ' 0000 CIP '
                   CC-CLIENT-ID ' VERIFIED (DOCUMENTARY)'.
      *> RULE CLI-BR-021 COMPLIANCE DECISION ON A WATCH-LIST HIT:
      *> T TRUE MATCH -> BL, RST-OFAC, ACCOUNTS RESTRICTED (FROZEN);
      *> F FALSE POSITIVE -> FP (THE SAME ENTRY IS NOT RE-ALERTED)
       7100-AML-DECISION.
           PERFORM 2200-READ-CLIENT
           IF NOT REQ-OK
               EXIT PARAGRAPH
           END-IF
           EVALUATE TRUE
               WHEN MT-APPROVED-BY = SPACES
                   MOVE 'AML DECISION NEEDS CMP-AML APPROVER' TO WS-MSG
               WHEN NOT CC-WATCH-REVIEW
                   MOVE 'NO OPEN WATCH-LIST HIT FOR THE CLIENT'
                     TO WS-MSG
               WHEN MT-DECISION NOT = 'T' AND NOT = 'F'
                   MOVE 'DECISION MUST BE T OR F' TO WS-MSG
               WHEN OTHER
                   CONTINUE
           END-EVALUATE
           IF WS-MSG NOT = SPACES
               MOVE '1021' TO WS-CODE
               MOVE 'CLI-BR-021' TO WS-RULE
               MOVE 'MT-DECISION' TO WS-FIELD
               MOVE MT-DECISION TO WS-VALUE
               MOVE 'N' TO WS-OK
               EXIT PARAGRAPH
           END-IF
           IF MT-DECISION = 'T'
               MOVE 'BL' TO CC-WATCH-STATUS
               PERFORM 2800-REWRITE-CLIENT
               MOVE 'SYNC' TO WS-ACT-OP
               PERFORM 8500-CLIENT-ACCOUNTS
               MOVE 'RSTA' TO WS-ACT-OP
               MOVE 'RST-OFAC' TO WS-RST-CODE
               MOVE 99991231 TO WS-RST-EXPIRY
               PERFORM 8500-CLIENT-ACCOUNTS
               MOVE 'STAT' TO WS-ACT-OP
               MOVE 'RESTRICT' TO WS-NEW-STATUS
               PERFORM 8500-CLIENT-ACCOUNTS
           ELSE
               MOVE 'FP' TO CC-WATCH-STATUS
               PERFORM 2800-REWRITE-CLIENT
               MOVE 'SYNC' TO WS-ACT-OP
               PERFORM 8500-CLIENT-ACCOUNTS
           END-IF
           ADD 1 TO WS-CNT-OTHER
           DISPLAY 'CLIB1100 RESULT ' MT-REQUEST-ID ' 0000 AML '
                   CC-CLIENT-ID ' WATCH ' CC-WATCH-STATUS ' ENTRY '
                   CC-WATCH-ENTRY-ID ' BY ' MT-APPROVED-BY
           DISPLAY 'WC.EVT.CLI.AML.DECISION ' CC-CLIENT-ID ' '
                   CC-WATCH-STATUS.
      *> RULE CLI-BR-022 HIGH RISK NEEDS EDD APPROVAL (ROLE CMP-AML)
       7200-EDD-APPROVED.
           PERFORM 2200-READ-CLIENT
           IF NOT REQ-OK
               EXIT PARAGRAPH
           END-IF
           IF MT-APPROVED-BY = SPACES
               MOVE '1022' TO WS-CODE
               MOVE 'CLI-BR-022' TO WS-RULE
               MOVE 'MT-APPROVED-BY' TO WS-FIELD
               MOVE 'EDD APPROVAL NEEDS CMP-AML APPROVER' TO WS-MSG
               MOVE 'N' TO WS-OK
               EXIT PARAGRAPH
           END-IF
           MOVE 'APPR' TO CC-EDD-STATUS
           PERFORM 2800-REWRITE-CLIENT
           ADD 1 TO WS-CNT-OTHER
           DISPLAY 'CLIB1100 RESULT ' MT-REQUEST-ID ' 0000 EDD '
                   CC-CLIENT-ID ' APPROVED BY ' MT-APPROVED-BY.
      *> RULE CLI-BR-023 COMPLETED REVIEW RESTARTS THE CYCLE AND LIFTS
      *> RST-KYC
       7300-KYC-REVIEWED.
           PERFORM 2200-READ-CLIENT
           IF NOT REQ-OK
               EXIT PARAGRAPH
           END-IF
           MOVE RX-BUS-DATE TO CC-LAST-REVIEW-DATE WS-DT-IN
           EVALUATE CC-RISK-RATING
               WHEN 'HIGH' MOVE 12 TO WS-DT-MONTHS
               WHEN 'MED ' MOVE 24 TO WS-DT-MONTHS
               WHEN OTHER  MOVE 36 TO WS-DT-MONTHS
           END-EVALUATE
           PERFORM 8100-ADD-MONTHS
           MOVE WS-DT-OUT TO CC-NEXT-REVIEW-DATE
           PERFORM 2800-REWRITE-CLIENT
           MOVE 'SYNC' TO WS-ACT-OP
           PERFORM 8500-CLIENT-ACCOUNTS
           MOVE 'RSTD' TO WS-ACT-OP
           MOVE 'RST-KYC' TO WS-RST-CODE
           PERFORM 8500-CLIENT-ACCOUNTS
           ADD 1 TO WS-CNT-OTHER
           DISPLAY 'CLIB1100 RESULT ' MT-REQUEST-ID ' 0000 KYC REVIEW '
                   CC-CLIENT-ID ' NEXT ' CC-NEXT-REVIEW-DATE.
       COPY CLIPCOMN.
       COPY WCPSTD.
